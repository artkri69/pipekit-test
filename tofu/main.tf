provider "docker" {}

resource "terraform_data" "k3d_cluster" {
  input = {
    name  = var.k3d_cluster_name
    image = "rancher/k3s:${var.k3s_version}"
  }

  provisioner "local-exec" {
    command = <<-EOT
      if ! k3d cluster list | awk '{print $1}' | grep -qx "${self.input.name}"; then
        k3d cluster create ${self.input.name}           --image ${self.input.image}           --servers 1           --agents 0           -p "8080:80@loadbalancer"
      fi
    EOT
  }

  provisioner "local-exec" {
    when = destroy
    command = "k3d cluster delete ${self.input.name} || true"
  }
}

resource "docker_volume" "postgres_data" {
  name = "postgres-infra-takehome-data"
}

resource "docker_image" "postgres" {
  name         = "postgres:16-alpine"
  keep_locally = true
}

resource "docker_container" "postgres" {
  name  = "postgres-infra-takehome"
  image = docker_image.postgres.image_id

  env = [
    "POSTGRES_PASSWORD=${var.postgres_password}",
    "POSTGRES_DB=app"
  ]

  ports {
    internal = 5432
    external = var.postgres_port
  }

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/var/lib/postgresql/data"
  }

  restart = "unless-stopped"
}

resource "terraform_data" "wait_for_postgres" {
  depends_on = [docker_container.postgres]

  provisioner "local-exec" {
    command = <<-EOT
      for i in $(seq 1 60); do
        if docker exec postgres-infra-takehome pg_isready -U postgres >/dev/null 2>&1; then
          exit 0
        fi
        sleep 2
      done
      echo "PostgreSQL did not become ready in time" >&2
      exit 1
    EOT
  }
}

provider "postgresql" {
  host            = "localhost"
  port            = var.postgres_port
  username        = "postgres"
  password        = var.postgres_password
  database        = "postgres"
  sslmode         = "disable"
  connect_timeout = 15
  superuser       = true
}

resource "postgresql_database" "postgrest" {
  name       = "postgrest"
  depends_on = [terraform_data.wait_for_postgres]
}

resource "postgresql_role" "web_anon" {
  name       = "web_anon"
  login      = false
  depends_on = [postgresql_database.postgrest]
}

resource "postgresql_role" "postgrest_app" {
  name       = var.postgrest_db_user
  login      = true
  superuser  = true
  password   = var.postgrest_db_password
  depends_on = [postgresql_database.postgrest]
}

resource "postgresql_grant_role" "grant_web_anon_to_postgrest_app" {
  role       = postgresql_role.postgrest_app.name
  grant_role = postgresql_role.web_anon.name
  depends_on = [postgresql_role.web_anon, postgresql_role.postgrest_app]
}

resource "terraform_data" "postgrest_namespace_and_secret" {
  depends_on = [
    terraform_data.k3d_cluster,
    postgresql_role.postgrest_app,
    postgresql_role.web_anon
  ]

  input = {
    db_user     = var.postgrest_db_user
    db_password = var.postgrest_db_password
    db_host     = "host.k3d.internal"
    db_port     = var.postgres_port
    db_name     = postgresql_database.postgrest.name
  }

  provisioner "local-exec" {
    command = <<-EOT
      kubectl create namespace postgrest --dry-run=client -o yaml | kubectl apply -f -
      kubectl -n postgrest create secret generic postgrest-env         --from-literal=PGRST_DB_URI=postgres://${self.input.db_user}:${self.input.db_password}@${self.input.db_host}:${self.input.db_port}/${self.input.db_name}         --from-literal=PGRST_DB_SCHEMAS=public         --from-literal=PGRST_DB_ANON_ROLE=web_anon         --dry-run=client -o yaml | kubectl apply -f -
    EOT
  }
}
