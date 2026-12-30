terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
  }
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "kind-devops"
}

variable "image" {
  type    = string
  default = "task-api:v1"
}

variable "replicas" {
  type    = number
  default = 2
}

resource "kubernetes_namespace" "app" {
  metadata {
    name = "tasks"
  }
}

resource "kubernetes_deployment" "redis" {
  metadata {
    name      = "redis"
    namespace = kubernetes_namespace.app.metadata[0].name
  }
  spec {
    replicas = 1
    selector {
      match_labels = { app = "redis" }
    }
    template {
      metadata {
        labels = { app = "redis" }
      }
      spec {
        container {
          name  = "redis"
          image = "redis:7-alpine"
          port {
            container_port = 6379
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "redis" {
  metadata {
    name      = "redis"
    namespace = kubernetes_namespace.app.metadata[0].name
  }
  spec {
    selector = { app = "redis" }
    port {
      port = 6379
    }
  }
}

resource "kubernetes_deployment" "api" {
  metadata {
    name      = "task-api"
    namespace = kubernetes_namespace.app.metadata[0].name
  }
  spec {
    replicas = var.replicas
    selector {
      match_labels = { app = "task-api" }
    }
    template {
      metadata {
        labels = { app = "task-api" }
      }
      spec {
        container {
          name              = "api"
          image             = var.image
          image_pull_policy = "IfNotPresent"
          port {
            container_port = 8000
          }
          env {
            name  = "REDIS_HOST"
            value = kubernetes_service.redis.metadata[0].name
          }
          readiness_probe {
            http_get {
              path = "/ready"
              port = 8000
            }
          }
          liveness_probe {
            http_get {
              path = "/health"
              port = 8000
            }
            initial_delay_seconds = 5
          }
          resources {
            requests = { cpu = "50m", memory = "64Mi" }
            limits   = { cpu = "250m", memory = "128Mi" }
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "api" {
  metadata {
    name      = "task-api"
    namespace = kubernetes_namespace.app.metadata[0].name
  }
  spec {
    type     = "NodePort"
    selector = { app = "task-api" }
    port {
      port        = 8000
      target_port = 8000
      node_port   = 30080
    }
  }
}
