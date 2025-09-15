############################################
# Provider & Variables
############################################
provider "aws" {
  region = "eu-central-1"
}

variable "lambda_image_uri" {
  description = "ECR image URI for the Lambda function "
  type        = string
}

variable "db_username" {
  description = "Database username"
  type        = string
  default     = "admin"
}

variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
  default     = "admin_123"
}

############################################
# VPC
############################################
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"

  tags = {
    Name = "main-vpc"
  }
}

resource "aws_internet_gateway" "gateway" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main-gateway"
  }
}

resource "aws_subnet" "public1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "eu-central-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "public subnet 1"
  }
}

resource "aws_subnet" "public2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "eu-central-1b"
  map_public_ip_on_launch = true

  tags = {
    Name = "public subnet 2"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gateway.id
  }

  tags = {
    Name = "public-rt"
  }
}

resource "aws_route_table_association" "public1" {
  subnet_id      = aws_subnet.public1.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public2" {
  subnet_id      = aws_subnet.public2.id
  route_table_id = aws_route_table.public.id
}

############################################
# Security Groups
############################################
resource "aws_security_group" "ssh_access" {
  vpc_id      = aws_vpc.main.id
  name        = "allow-ssh"
  description = "Allow inbound SSH traffic"

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # tighten in production
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "lambda_sg" {
  vpc_id      = aws_vpc.main.id
  name        = "lambda-sg"
  description = "Lambda outbound to RDS Proxy"

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "lambda-sg"
  }
}

resource "aws_security_group" "rds_proxy_sg" {
  vpc_id      = aws_vpc.main.id
  name        = "rds-proxy-sg"
  description = "Inbound MySQL from app clients; outbound to DB"

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "rds-proxy-sg"
  }
}

resource "aws_security_group_rule" "rds_proxy_ingress_from_lambda" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  security_group_id        = aws_security_group.rds_proxy_sg.id
  source_security_group_id = aws_security_group.lambda_sg.id
}

resource "aws_security_group_rule" "rds_proxy_ingress_from_ec2" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  security_group_id        = aws_security_group.rds_proxy_sg.id
  source_security_group_id = aws_security_group.ssh_access.id
}

resource "aws_security_group" "rds_access" {
  vpc_id      = aws_vpc.main.id
  name        = "rds-access-sg"
  description = "Allow RDS access from RDS Proxy"

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "rds-access-sg"
  }
}

resource "aws_security_group_rule" "rds_ingress_from_proxy" {
  type                     = "ingress"
  from_port                = 3306
  to_port                  = 3306
  protocol                 = "tcp"
  security_group_id        = aws_security_group.rds_access.id
  source_security_group_id = aws_security_group.rds_proxy_sg.id
}

############################################
# RDS
############################################
resource "aws_db_subnet_group" "default" {
  name       = "rds-subnet-group"
  subnet_ids = [aws_subnet.public1.id, aws_subnet.public2.id]

  tags = {
    Name = "RDSSubnetGroup"
  }
}

resource "aws_db_instance" "vvuq_db" {
  instance_class          = "db.t3.micro"
  identifier              = "my-rds-db"
  allocated_storage       = 20
  storage_type            = "gp2"
  engine                  = "mysql"
  engine_version          = "8.0"
  username                = var.db_username
  password                = var.db_password
  db_subnet_group_name    = aws_db_subnet_group.default.name
  vpc_security_group_ids  = [aws_security_group.rds_access.id]
  skip_final_snapshot     = true
  publicly_accessible     = false
  multi_az                = false
  backup_retention_period = 1
  db_name                 = "cloud_vvuq"
}

############################################
# RDS Proxy
############################################
resource "aws_secretsmanager_secret" "db_credentials" {
  name = "rds-proxy-credentials"
}

resource "aws_secretsmanager_secret_version" "db_credentials_ver" {
  secret_id     = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = var.db_username,
    password = var.db_password
  })
}

resource "aws_iam_role" "rds_proxy_role" {
  name = "rds-proxy-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "rds.amazonaws.com" },
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "rds_proxy_secret_access" {
  name        = "rds-proxy-secret-access"
  description = "Allow RDS Proxy to read DB credentials secret"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect   = "Allow",
      Action   = [
        "secretsmanager:GetSecretValue",
        "secretsmanager:DescribeSecret"
      ],
      Resource = aws_secretsmanager_secret.db_credentials.arn
    }]
  })
}

resource "aws_iam_role_policy_attachment" "rds_proxy_role_attach" {
  role       = aws_iam_role.rds_proxy_role.name
  policy_arn = aws_iam_policy.rds_proxy_secret_access.arn
}

resource "aws_db_proxy" "mysql_proxy" {
  name                = "mysql-rds-proxy"
  debug_logging       = false
  engine_family       = "MYSQL"
  idle_client_timeout = 1800
  require_tls         = false
  role_arn            = aws_iam_role.rds_proxy_role.arn

  auth {
    auth_scheme = "SECRETS"
    iam_auth    = "DISABLED"
    secret_arn  = aws_secretsmanager_secret.db_credentials.arn
  }

  vpc_security_group_ids = [aws_security_group.rds_proxy_sg.id]
  vpc_subnet_ids         = [aws_subnet.public1.id, aws_subnet.public2.id]

  depends_on = [
    aws_secretsmanager_secret_version.db_credentials_ver
  ]
}

resource "aws_db_proxy_default_target_group" "default" {
  db_proxy_name = aws_db_proxy.mysql_proxy.name

  connection_pool_config {
    max_connections_percent      = 90
    max_idle_connections_percent = 50
    connection_borrow_timeout    = 120
    init_query                   = ""
  }
}

resource "aws_db_proxy_target" "attach_db" {
  db_proxy_name          = aws_db_proxy.mysql_proxy.name
  target_group_name      = aws_db_proxy_default_target_group.default.name
  db_instance_identifier = aws_db_instance.vvuq_db.identifier
}

output "rds_proxy_endpoint" {
  value = aws_db_proxy.mysql_proxy.endpoint
}

############################################
# EC2
############################################
data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  owners = ["099720109477"] # Canonical
}

resource "aws_instance" "vvuq_hypervisor" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t2.micro"

  subnet_id = aws_subnet.public1.id

  tags = {
    Name = "terraform_bubabia"
  }

  key_name = "MyPairBubaBiba"

  vpc_security_group_ids = [aws_security_group.ssh_access.id]

  provisioner "file" {
    source      = "../EasyVVUQ/src/easyvvuq"
    destination = "/home/ubuntu/easyvvuq"

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./private_key.pem")
      host        = self.public_ip
    }
  }

  provisioner "file" {
    source      = "../CloudVVUQ/cloudvvuq"
    destination = "/home/ubuntu/cloudvvuq"

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./private_key.pem")
      host        = self.public_ip
    }
  }

  provisioner "file" {
    source      = "../vm-src/"
    destination = "/home/ubuntu/"

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./private_key.pem")
      host        = self.public_ip
    }
  }


  provisioner "remote-exec" {
    inline = [
      "sudo apt update",
      "sudo apt install python3-pip mysql-client-8.0 -y",
      "pip3 install --break-system-packages -r requirements.txt"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./private_key.pem")
      host        = self.public_ip
    }
  }
}

output "ec2_ip" {
  value = aws_instance.vvuq_hypervisor.public_ip
}

############################################
# Lambda (container image) + public Function URL
############################################
resource "aws_iam_role" "lambda_exec" {
  name = "lambda-exec-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "lambda.amazonaws.com" },
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic_logs" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_vpc_access" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

resource "aws_lambda_function" "api" {
  function_name = "container-lambda-api"
  package_type  = "Image"
  image_uri     = var.lambda_image_uri

  role        = aws_iam_role.lambda_exec.arn
  timeout     = 300
  memory_size = 3072
  architectures = ["arm64"]

  vpc_config {
    subnet_ids         = [aws_subnet.public1.id, aws_subnet.public2.id]
    security_group_ids = [aws_security_group.lambda_sg.id]
  }

  environment {
    variables = {
      DB_HOST     = aws_db_proxy.mysql_proxy.endpoint
      DB_USER     = var.db_username
      DB_PASSWORD = var.db_password
      DB_ENGINE   = "mysql"
    }
  }

  depends_on = [
    aws_db_proxy_target.attach_db,
    aws_iam_role_policy_attachment.lambda_basic_logs,
    aws_iam_role_policy_attachment.lambda_vpc_access
  ]
}

resource "aws_lambda_function_url" "api_url" {
  function_name      = aws_lambda_function.api.function_name
  authorization_type = "NONE"

  cors {
    allow_credentials = false
    allow_headers     = ["*"]
    allow_methods     = ["GET", "POST"]
    allow_origins     = ["*"]
    max_age           = 3600
  }
}

output "lambda_function_url" {
  value = aws_lambda_function_url.api_url.function_url
}

