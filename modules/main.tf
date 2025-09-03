provider "aws" {
  region = local.region
}

data "aws_availability_zones" "available" {}

locals {
  region = "af-south-1"
  name   = "ecs-payment-manager"

  vpc_cidr = "11.0.0.0/16"
  azs      = slice(data.aws_availability_zones.available.names, 0, 1)

  container_name = "participant-a-pm"
  container_port = 8080

  tags = {
    Name       = local.name
    Example    = local.name
  }
}

################################################################################
# Cluster
################################################################################

module "ecs_cluster" {
  source = "./aws-ecs/cluster"

  name = local.name

  # Capacity provider
  default_capacity_provider_strategy = {
    FARGATE = {
      weight = 50
      base   = 20
    }
    FARGATE_SPOT = {
      weight = 50
    }
  }

  tags = local.tags
}

################################################################################
# Service
################################################################################

module "ecs_service" {
  source = "./aws-ecs/service"

  name        = local.name
  cluster_arn = module.ecs_cluster.arn

  cpu    = 2048
  memory = 4096

  # Enables ECS Exec
  enable_execute_command = true
  container_definitions = {
    redis = {
      cpu       = 256
      memory    = 512
      essential = true
      image     = "bitnami/redis:7.0.8-debian-11-r0"

      portMappings = [
        {
          name          = "redis"
          containerPort = 6379
          hostPort      = 6379
          protocol      = "tcp"
        }
      ]

      environment = [
        { name = "ALLOW_EMPTY_PASSWORD",   value = "yes" },
        { name = "REDIS_PORT",             value = "6379" },
        { name = "REDIS_REPLICATION_MODE", value = "master" },
        { name = "REDIS_TLS_ENABLED",      value = "no" }
      ]

      readonlyRootFilesystem = false
      memoryReservation      = 128

      restartPolicy = {
        enabled              = true
        ignoredExitCodes     = [1]
        restartAttemptPeriod = 60
      }
    }
   
#   sdk-scheme-adapter = {
#      cpu       = 512
#      memory    = 1024
#      essential = true
#      image     = "mojaloop/sdk-scheme-adapter:v24.9.0"
#      command   = ["sh", "-c", "yarn start:api-svc"]
#      portMappings = [
#        {
#          name          = "sdk-scheme-adapter-https"
#          containerPort = 4000
#          hostPort      = 4000
#          protocol      = "tcp"
#        },
#        {
#          name          = "sdk-scheme-adapter-outbound"
#          containerPort = 4001
#          hostPort      = 4001
#          protocol      = "tcp"
#        }
#      ]
#      dependsOn = [
#        {
#          containerName = "redis"
#          condition     = "START"
#        }
#      ]
#      environment = [
#        { name = "API_TYPE",                          value = "iso20022" },
#        { name = "ILP_VERSION",                       value = "4" },
#        { name = "CACHE_URL",                         value = "redis://redis:6379" },
#        { name = "ENABLE_OAUTH_TOKEN_ENDPOINT",       value = "false" },
#        { name = "ENABLE_BACKEND_EVENT_HANDLER",      value = "false" },
#        { name = "ENABLE_FSPIOP_EVENT_HANDLER",       value = "false" },
#        { name = "ENABLE_TEST_FEATURES",              value = "true" },
#        { name = "INBOUND_LISTEN_PORT",               value = "4000" },
#        { name = "IN_CA_CERT_PATH",                   value = "/secrets/inbound-cacert.pem" },
#        { name = "IN_SERVER_CERT_PATH",               value = "/secrets/inbound-cert.pem" },
#        { name = "IN_SERVER_KEY_PATH",                value = "/secrets/inbound-key.pem" },
#        { name = "JWS_SIGNING_KEY_PATH",              value = "/jwsSigningKey.key" },
#        { name = "JWS_VERIFICATION_KEYS_DIRECTORY",   value = "/jwsVerificationKeys" },
#        { name = "METRICS_SERVER_LISTEN_PORT",        value = "4004" },
#        { name = "MULTIPLE_PARTIES_RESPONSE",         value = "false" },
#        { name = "MGMT_API_WS_URL",                   value = "management-api" },
#        { name = "MGMT_API_WS_PORT",                  value = "4005" },
#        { name = "OUTBOUND_LISTEN_PORT",              value = "4001" },
#        { name = "TEST_LISTEN_PORT",                  value = "4002" },
#        { name = "RESOURCE_VERSIONS",                 value = "transfers=2.0,quotes=2.0,participants=2.0,parties=2.0,transactionRequests=1.1" },
#        { name = "FSPIOP_API_SERVER_MAX_REQUEST_BYTES", value = "209715200" },
#        { name = "BACKEND_API_SERVER_MAX_REQUEST_BYTES", value = "209715200" },
#        { name = "WSO2_BEARER_TOKEN",                 value = "7718fa9b-be13-3fe7-87f0-a12cf1628168" }
#      ]
#      mountPoints = [
#        {
#          sourceVolume  = "inbound-cacert"
#          containerPath = "/secrets/inbound-cacert.pem"
#          readOnly      = false
#        },
#        {
#          sourceVolume  = "inbound-cert"
#          containerPath = "/secrets/inbound-cert.pem"
#          readOnly      = false
#        },
#        {
#          sourceVolume  = "inbound-key"
#          containerPath = "/secrets/inbound-key.pem"
#          readOnly      = false
#        },
#        {
#          sourceVolume  = "jwsSigningKey"
#          containerPath = "/jwsSigningKey.key"
#          readOnly      = false
#        },
#        {
#          sourceVolume  = "jwsVerificationKeys"
#          containerPath = "/jwsVerificationKeys"
#          readOnly      = false
#        }
#      ]
#
#      readonlyRootFilesystem = false
#      memoryReservation      = 256
#
#      restartPolicy = {
#        enabled              = true
#        ignoredExitCodes     = [1]
#        restartAttemptPeriod = 60
#      }
#   }
    frontend = {
      cpu       = 512
      memory    = 1024
      essential = true
      image     = "pm4ml/mojaloop-payment-manager-ui:1.17.6"
      portMappings = [
        {
          name          = "frontend"
          containerPort = 8080
          hostPort      = 8080
          protocol      = "tcp"
        }
      ]
      environment = [
        {
          name  = "API_BASE_URL"
          value = "http://experience-api:3000"
        }
      ]
      # Example image used requires access to write to root filesystem
      readonlyRootFilesystem = false
      restartPolicy = {
        enabled              = true
        ignoredExitCodes     = [1]
        restartAttemptPeriod = 60
      }
      memoryReservation = 100
    }
  }
  ephemeral_storage = {
    size_in_gib = 100
  }
  volume = {
    inbound-cacert = {
      name = "inbound-cacert"
      #host_path =  "/mnt/inbound-cacert"
    },
    inbound-cert = {
      name = "inbound-cert"
     # host_path =  "/mnt/inbound-cert"
    },
    inbound-key = {
      name = "inbound-key"
     # host_path =  "/mnt/inbound-key"
    },
    jwsSigningKey = {
      name = "jwsSigningKey"
     # host_path = "/mnt/jwsSigningKey"
    },
    jwsVerificationKeys = {
      name = "jwsVerificationKeys"
     # host_path = "/mnt/jwsVerificationKeys"
    }
  }  
  tags = local.tags
  subnet_ids = module.vpc.private_subnets
  
  security_group_ingress_rules = {
    #alb_3000 = {
    #  description                  = "Service port"
    #  from_port                    = local.container_port
    #  ip_protocol                  = "tcp"
    #  referenced_security_group_id = module.alb.security_group_id
    #}
    all = {
      ip_protocol = "-1"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
  security_group_egress_rules = {
    all = {
      ip_protocol = "-1"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
  depends_on = [
    aws_iam_role.ecs_elb_permissions,
    aws_iam_role_policy_attachment.ecs_service_role,
    aws_iam_role_policy_attachment.ecs_elb_management_role
  ]
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = local.name
  cidr = local.vpc_cidr

  azs             = local.azs
  private_subnets = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 4, k)]
  public_subnets  = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 8, k + 48)]

  enable_nat_gateway = true
  single_nat_gateway = true

  tags = local.tags
}

resource "aws_iam_role" "ecs_elb_permissions" {
  name = "${local.name}-ecs-elb-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = [
            "ecs-tasks.amazonaws.com",
            "ecs.amazonaws.com",
          ]
        }
      }
    ]
  })
}

# for example purposes only
resource "aws_iam_role_policy_attachment" "ecs_service_role" {
  role       = aws_iam_role.ecs_elb_permissions.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEC2ContainerServiceRole"
}
resource "aws_iam_role_policy_attachment" "ecs_elb_management_role" {
  role       = aws_iam_role.ecs_elb_permissions.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonECSInfrastructureRolePolicyForLoadBalancers"
}
