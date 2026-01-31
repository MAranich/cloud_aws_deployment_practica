
#####################################
##########       VPC       ##########
#####################################
# (and the subnets)

/* 
module "vpc" {
  source = "terraform-aws-modules/vpc/aws"

  name = "${var.prefix}-vpc"
  cidr = "${var.vpc_addr_prefix}.0.0/16"

  
  # tier publico (254 maquinas por red)
  public_subnets = [
    "${var.vpc_addr_prefix}.7.0/24", 
    "${var.vpc_addr_prefix}.8.0/24"
  ]

  # las 2 primeras són tier interno (1024 maquinas) 
  # y las 2 ultimas són tier privado (254 maquinas)
  private_subnets = [
    "${var.vpc_addr_prefix}.0.0/22", 
    "${var.vpc_addr_prefix}.4.0/22", 
    "${var.vpc_addr_prefix}.5.0/24", 
    "${var.vpc_addr_prefix}.6.0/24"
  ]



  enable_dns_hostnames = true
  enable_dns_support   = true

  enable_nat_gateway = false


  tags = {
    proyecto = cybersec 
    funcion = red
  }
}
 */



#####################################
##########     Buckets     ##########
#####################################


# Bucket (privado) de datos
resource "aws_s3_bucket" "private_bucket_2" {
  bucket = "cloud-cybersecurity-private-bucket-${var.bucket_postfix}"

  tags = {
    proyecto = "cybersec"
    funcion  = "datos"
  }
}


# Create public bucket (Enable static website hosting)
resource "aws_s3_bucket" "public_bucket" {
  bucket = "cloud-cybersecurity-public-bucket-${var.bucket_postfix}"

  tags = {
    proyecto = "cybersec"
    funcion  = "web"
  }
}


### PRIVATE Bucket configurations ###


# Policy para el IAM para dar accesso a los usuarios adequados
/* resource "aws_iam_policy" "private_bucket_2_access" {
  name = "private_bucket_2_access"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = "${aws_s3_bucket.private_bucket_2.arn}/*"
      }
    ]
  })
}
 */


### PUBLIC Bucket configurations ###

# Allow public access for public bucket
resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.public_bucket.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_website_configuration" "website" {
  bucket = aws_s3_bucket.public_bucket.id

  index_document {
    suffix = "index.html"
  }
}



# Public read policy
resource "aws_s3_bucket_policy" "website" {
  bucket = aws_s3_bucket.public_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.public_bucket.arn}/*"
      }
    ]
  })
}

# Bucket contents

resource "aws_s3_object" "upload_csv" {
  bucket = aws_s3_bucket.private_bucket_2.id
  key    = "pokemon.csv"
  source = "pokemon.csv"
}

resource "aws_s3_object" "upload_html" {
  bucket       = aws_s3_bucket.public_bucket.id
  key          = "index.html"
  source       = "index.html"
  content_type = "text/html"
}



#####################################
##########   SUBNETWORKS   ##########
#####################################
# + VPC

resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    proyecto = "cybersec"
    funcion  = "red"
  }
}


### PUBLIC SUBNET ###

/*
  # distribucion de subnets
  # tier publico (254 maquinas por red)
  public_subnets = [
    "${var.vpc_addr_prefix}.10.0/24", 
    "${var.vpc_addr_prefix}.11.0/24", 
  ]

  # las 2 primeras són tier interno (1024 maquinas) 
  # y las 2 ultimas són tier privado (254 maquinas)
  private_subnets = [
    "${var.vpc_addr_prefix}.0.0/22", 
    "${var.vpc_addr_prefix}.4.0/22", 
    "${var.vpc_addr_prefix}.8.0/24", 
    "${var.vpc_addr_prefix}.9.0/24", 
  ]
*/

# Public subnetworks
resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.10.0/24"
  availability_zone       = "${var.region}a"
  map_public_ip_on_launch = true

  tags = {
    Name     = "public_a"
    proyecto = "cybersec"
    funcion  = "red"
  }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.11.0/24"
  availability_zone       = "${var.region}b"
  map_public_ip_on_launch = true

  tags = {
    Name     = "public_b"
    proyecto = "cybersec"
    funcion  = "red"
  }
}



# Internet gateway
resource "aws_internet_gateway" "internet-gateway" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main"
  }
}

# Public Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.internet-gateway.id
  }

}

resource "aws_route_table_association" "public_a_assoc" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b_assoc" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}


### Private subnet ###

# NAT Gateway (for private subnet)
resource "aws_eip" "nat_eip_a" { domain = "vpc" }
resource "aws_eip" "nat_eip_b" { domain = "vpc" }


resource "aws_nat_gateway" "nat_a" {
  allocation_id = aws_eip.nat_eip_a.id
  subnet_id     = aws_subnet.public_a.id

  tags = {
    Name = "nat-gateway-a"
  }
}

resource "aws_nat_gateway" "nat_b" {
  allocation_id = aws_eip.nat_eip_b.id
  subnet_id     = aws_subnet.public_b.id

  tags = {
    Name = "nat-gateway-b"
  }
}


# Private Subnet
resource "aws_subnet" "private_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.8.0/24"
  availability_zone = "${var.region}a"

  tags = {
    Name     = "private_a"
    proyecto = "cybersec"
    funcion  = "red"
  }
}

resource "aws_subnet" "private_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.9.0/24"
  availability_zone = "${var.region}b"

  tags = {
    Name     = "private_b"
    proyecto = "cybersec"
    funcion  = "red"
  }
}


# Private Route Table
resource "aws_route_table" "private-a" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_a.id
  }

  tags = {
    Name = "private-rt-a"
  }
}

# Private Route Table
resource "aws_route_table" "private-b" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_b.id
  }

  tags = {
    Name = "private-rt-b"
  }
}

resource "aws_route_table_association" "private_a_assoc" {
  subnet_id      = aws_subnet.private_a.id
  route_table_id = aws_route_table.private-a.id
}

resource "aws_route_table_association" "private_b_assoc" {
  subnet_id      = aws_subnet.private_b.id
  route_table_id = aws_route_table.private-b.id
}


### Internal Subnet ### 
resource "aws_subnet" "internal_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.0.0/22"
  availability_zone = "${var.region}a"

  tags = {
    Name     = "internal_a"
    proyecto = "cybersec"
    funcion  = "red"
  }
}

resource "aws_subnet" "internal_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.4.0/22"
  availability_zone = "${var.region}b"

  tags = {
    Name     = "internal_b"
    proyecto = "cybersec"
    funcion  = "red"
  }
}



# Internal Route Table
resource "aws_route_table" "internal" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "internal-rt"
  }
}

resource "aws_route_table_association" "internal_a_assoc" {
  subnet_id      = aws_subnet.internal_a.id
  route_table_id = aws_route_table.internal.id
}

resource "aws_route_table_association" "internal_b_assoc" {
  subnet_id      = aws_subnet.internal_b.id
  route_table_id = aws_route_table.internal.id
}




#####################################
########## SECURITY GROUPS ##########
#####################################

### albsg

resource "aws_security_group" "albsg" {
  name        = "albsg"
  description = "Application Load Balancer Security Group"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name     = "albsg"
    proyecto = "cybersec"
    funcion  = "red"
  }
}

# Allow HTTP
resource "aws_vpc_security_group_ingress_rule" "albsg_in_rule_http" {
  security_group_id = aws_security_group.albsg.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
}

# Allow HTTP
resource "aws_vpc_security_group_ingress_rule" "albsg_in_rule_https" {
  security_group_id = aws_security_group.albsg.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}

# Egress: everything allowed by default

### appsg

resource "aws_security_group" "appsg" {
  name        = "appsg"
  description = "APPlication Security Group"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name     = "appsg"
    proyecto = "cybersec"
    funcion  = "red"
  }
}

# Allow only HTTP from albsg
resource "aws_vpc_security_group_ingress_rule" "appsg_from_albsg" {
  security_group_id = aws_security_group.appsg.id

  referenced_security_group_id = aws_security_group.albsg.id

  ip_protocol = "tcp"
  from_port   = 8080
  to_port     = 8080
}

# Egress: everything allowed by default

### bdsg

resource "aws_security_group" "bdsg" {
  name        = "bdsg"
  description = "Data Base Security Group"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name     = "bdsg"
    proyecto = "cybersec"
    funcion  = "red"
  }
}

# Allow only postgress requests from appsg
resource "aws_vpc_security_group_ingress_rule" "bdsg_from_appsg" {
  security_group_id = aws_security_group.bdsg.id

  referenced_security_group_id = aws_security_group.appsg.id

  ip_protocol = "tcp"
  from_port   = 5432
  to_port     = 5432
}

# Egress: everything allowed by default


####################################
############# DATABASE #############
####################################


resource "aws_db_subnet_group" "internal_subnet_group" {
  name = "db-subnet-group"

  subnet_ids = [
    aws_subnet.internal_a.id,
    aws_subnet.internal_b.id
  ]

  tags = {
    proyecto = "cybersec"
    funcion  = "datos"
  }
}



resource "aws_db_instance" "postgres" {
  identifier     = "database"
  engine         = "postgres"
  engine_version = "18"
  instance_class = var.rds_instance_type

  # storage capacity in gb
  allocated_storage     = 10
  max_allocated_storage = 50

  ## Add appropiate subnet
  db_subnet_group_name   = aws_db_subnet_group.internal_subnet_group.name
  vpc_security_group_ids = [aws_security_group.bdsg.id]

  multi_az            = true
  publicly_accessible = false

  username = "DatabaseUser"
  password = var.db_password

  skip_final_snapshot = true

  tags = {
    proyecto = "cybersec"
    funcion  = "datos"
  }
}



#####################################
########### LOAD BALANCER ###########
#####################################

# Create a target group
resource "aws_lb_target_group" "maintg" {
  name     = "maintg"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  # Not needed because we ude default config ??
  /* 
  health_check {
    enabled             = true
    path                = "/"
    port                = "traffic-port"
    protocol            = "HTTP"
    healthy_threshold   = 3
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    matcher             = "200"
  }
  */


  tags = {
    proyecto = "cybersec"
    funcion  = "lb"
  }
}

# Create a listener that sends all trafic to the target group
resource "aws_lb_listener" "listener" {
  load_balancer_arn = aws_lb.pokemonlb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.maintg.arn
  }
}

# Create a load balancer that sends everything to the listener. 
resource "aws_lb" "pokemonlb" {
  name               = "pokemonlb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.albsg.id]
  subnets            = [aws_subnet.public_a.id, aws_subnet.public_b.id]

  enable_deletion_protection = true


  /* 
  # No need (?)
  access_logs {
    bucket  = aws_s3_bucket.lb_logs.id
    prefix  = "test-lb"
    enabled = true
  }
 */

  # I think they are not needed, but just in case
  tags = {
    proyecto = "cybersec"
    funcion  = "lb"
  }
}


#####################################
######### COMPUTATION LAYER #########
#####################################

/* resource "aws_iam_role" "compute-role" {
  name = "compute-manipulator"

  assume_role_policy = jsonencode({
    "Version" : "2012-10-17",
    "Statement" : [
      {
        "Effect" : "Allow",
        "Action" : [
          "ec2:StartInstances",
          "ec2:StopInstances",
          "ec2:RebootInstances",
          "ec2:DescribeInstances",
          "ec2:TerminateInstances",
          "ec2:RunInstances",
          "ec2:CreateTags",
          "ec2:Describe*",
          "ec2:ModifyInstanceAttribute",
        ],
        "Resource" : "arn:aws:ec2:*"
      }
    ]
  })

  tags = {
    tag-key = "tag-value"
  }
} */

# No puedo crear roles. 
/* 
resource "aws_iam_role" "compute-role" {
  name = "cybersec-compute-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = { Service = "ec2.amazonaws.com" }
      }
    ]
  })
}

resource "aws_iam_role_policy" "s3_reader" {
  name = "s3-data-reader"
  role = aws_iam_role.compute-role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:ListBucket"]
        Resource = [
          aws_s3_bucket.private_bucket_2.arn,
          "${aws_s3_bucket.private_bucket_2.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "compute-profile" {
  name = "cybersec-ec2-profile"
  role = aws_iam_role.compute-role.name
}

 */

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }
}


resource "aws_launch_template" "launch-template" {
  name_prefix   = "cybersec-template-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.app_instance_type

  /*   iam_instance_profile {
    name = aws_iam_instance_profile.compute-profile.name
  } */

  user_data = filebase64("${path.module}/userdata.sh")

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.appsg.id]
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      proyecto = "cybersec"
      funcion  = "computacion"
    }
  }

  tags = {
    proyecto = "cybersec"
    funcion  = "computacion"
  }
}




resource "aws_autoscaling_group" "autoscaling-group" {
  desired_capacity = 2
  max_size         = 2
  min_size         = 2

  # availability_zones = ["${var.region}a", "${var.region}b"]
  vpc_zone_identifier = [aws_subnet.private_a.id, aws_subnet.private_b.id]
  target_group_arns   = [aws_lb_target_group.maintg.arn]

  launch_template {
    id      = aws_launch_template.launch-template.id
    version = "$Latest"
  }

  tag {
    key = "funcion"
    value = "computacion"
    propagate_at_launch = true
  }

  tag {
    key = "proyecto"
    value = "cybersec"
    propagate_at_launch = true
  }
}




















































