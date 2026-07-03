# steps
# 1- create the vpc
# 2- create the subnet form the vpc 
# 3- create route table and internet gw
# 4- provision ec2
# 5- deploy nginx docker container
# 6- create security group


provider "aws" {
  region = "us-east-1"
}


# 01- create vpc  using the 2 variables
resource "aws_vpc" "myapp-vpc" {
  cidr_block = var.vpc_cidr_block
  tags = {
    Name : "${var.env_prefix}-vpc"
  }
}

# 02- create subnet from the vpc 
resource "aws_subnet" "myapp-subnet-1" {
  vpc_id            = aws_vpc.myapp-vpc.id
  cidr_block        = var.subnet_cidr_block
  availability_zone = var.avail_zone
  tags = {
    Name : "${var.env_prefix}-subnet-1"
  }

}

# 03- create the internet gateway using the vpcid
resource "aws_internet_gateway" "myapp-igw" {
  vpc_id = aws_vpc.myapp-vpc.id
  tags = {
    Name : "${var.env_prefix}-igw"
  }

}

# 04- create route table with route 0.0.0.0/0 to the internet gw
resource "aws_route_table" "myapp-route-table" {
  vpc_id = aws_vpc.myapp-vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myapp-igw.id
  }
  tags = {
    Name : "${var.env_prefix}-rtb"
  }
}


# 05- assosiate the route table with the subnet id
resource "aws_route_table_association" "a-rtb-subnet" {
  subnet_id = aws_subnet.myapp-subnet-1.id
  route_table_id = aws_route_table.myapp-route-table.id
}

/*-------------------------------------------------
# if we want to use main rtb and if you used this so no need to do subnet association as it is already did by default 
resource "aws_default_route_table" "main-rtb" {
  default_route_table_id = aws_vpc.myapp-vpc.default_route_table_id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myapp-igw.id
  }
  tags = {
    Name : "${var.env_prefix}-main-rtb"
  }
}-------------------------------------------------*/


# 06- create security group and allow port 22 and 8080 for source ip 0.0.0.0/0
resource "aws_security_group" "myapp-sg" {
  name = "myapp-sg"
  vpc_id = aws_vpc.myapp-vpc.id

/*-------------------------------------------------
  ingress {
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = [var.my_ip]
  }
    ingress {
    from_port = 8080
    to_port = 8080
    protocol = "tcp"
    #cidr_blocks = [var.my_ip]
    cidr_blocks = [var.my_ip]
  }-------------------------------------------------*/

# here at inbound allow all and at the outbound allow all 
  ingress{
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    prefix_list_ids = []
  }
  
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    prefix_list_ids = []
  }
  
  tags = {
    Name : "${var.env_prefix}-sg"
  }

}

/*------------------------------
# if you want to use the defualt security group
resource "aws_default_security_group" "default-sg" {
  vpc_id = aws_vpc.myapp-vpc.id

  ingress {
    from_port = 22
    to_port = 22
    protocol = "tcp"
    cidr_blocks = [var.my_ip]
  }
    ingress {
    from_port = 8080
    to_port = 8080
    protocol = "tcp"
    cidr_blocks = [var.my_ip]
  }
  
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = [var.my_ip]
    prefix_list_ids = []
  }
  
  tags = {
    Name : "${var.env_prefix}-defaylt-sg"
  }

}------------------------------*/

# 07- data source to git the ami with filter which name is "amzn2-ami-kernel-*-x86_64-gp2"
data "aws_ami" "latest-amazon-linux-image" {
  most_recent = true
  owners = [ "amazon" ]
  filter {
    name = "name"
    #values = ["amzn2-ami-kernel-*-x86_64-gp2"]
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
  filter {
    name = "virtualization-type"
    values = ["hvm"]
  }
}


# 08- output to print the ami id
output "aws_ami_id" {
  value = data.aws_ami.latest-amazon-linux-image.id
}

output "ec2_public_ip" {
  value = aws_instance.myapp-server.public_ip
}


# #09- create the ec2 using the data source 
# resource "aws_instance" "myapp-server" {
#   ami = data.aws_ami.latest-amazon-linux-image.id 
#   #ami = "ami-0f8482352d32efb3a"
#   instance_type = var.instance_type

#   subnet_id = aws_subnet.myapp-subnet-1.id
#   vpc_security_group_ids = [aws_security_group.myapp-sg.id]
#   availability_zone = var.avail_zone

#   associate_public_ip_address = true
#   key_name = "haytham-terraform-keypair"
#   tags = {
#     Name : "${var.env_prefix}-server"
#     #Name : "${var.env_prefix}-server-${count.index + 1}"
#   }
# }

# 9.1- create ssh key pair from my pulic ip which is in the "var.public_key_location" => "/Users/haytham/.ssh/id_ed25519.pub"
# ssh-keygen -t rsa -b 4096 -C "haytham@macbook"
resource "aws_key_pair" "ssh-key" {
  key_name = "haytham-terraform-keypair.pem"
  public_key = file(var.public_key_location)
}

# # 09.2- create the ec2 using the automated key pair and you can ssh using private keypair ssh -i ~/.ssh/id_rsa ec2-user@100.53.225.82
# resource "aws_instance" "myapp-server" {
#   ami = data.aws_ami.latest-amazon-linux-image.id 
#   #ami = "ami-0f8482352d32efb3a"
#   instance_type = var.instance_type

#   subnet_id = aws_subnet.myapp-subnet-1.id
#   vpc_security_group_ids = [aws_security_group.myapp-sg.id]
#   availability_zone = var.avail_zone

#   associate_public_ip_address = true
#   key_name = aws_key_pair.ssh-key.key_name  ### added this 
#   tags = {
#     Name : "${var.env_prefix}-server"
#     #Name : "${var.env_prefix}-server-${count.index + 1}"
#   }
# }

# # 10- install the ec2 with script that install docker and run a container
# resource "aws_instance" "myapp-server" {
#   ami = data.aws_ami.latest-amazon-linux-image.id
#   #ami = "ami-023c11a32b0207432" #redhat
#   # ami = "ami-0fe630eb857a6ec83" #redhat 8
#   #ami = "ami-0fc5d935ebf8bc3bc"  # this is ubuntu 22.04
#   #ami = "ami-06aa3f7caf3a30282"  # this is ubuntu 20.04
#   #count = 1
#   instance_type = var.instance_type

#   subnet_id = aws_subnet.myapp-subnet-1.id
#   vpc_security_group_ids = [aws_security_group.myapp-sg.id]
#   availability_zone = var.avail_zone

#   associate_public_ip_address = true
#   #key_name = "virginia.pem"
#   key_name = aws_key_pair.ssh-key.key_name  
  
#   user_data = <<-EOF
# #!/bin/bash
# set -eux

# yum update -y
# yum install -y docker

# systemctl enable docker
# systemctl start docker

# usermod -aG docker ec2-user

# docker pull nginx:latest
# docker run -d \
#   --name nginx \
#   --restart unless-stopped \
#   -p 8080:80 \
#   nginx:latest
# EOF
#   tags = {
#     Name : "${var.env_prefix}-server"
#     #Name : "${var.env_prefix}-server-${count.index + 1}"
#   }
# }

# #  10- install the ec2 with script that install docker and run a container
# resource "aws_instance" "myapp-server" {
#   ami                         = data.aws_ami.latest-amazon-linux-image.id
#   instance_type               = var.instance_type
#   subnet_id                   = aws_subnet.myapp-subnet-1.id
#   vpc_security_group_ids      = [aws_security_group.myapp-sg.id]
#   availability_zone           = var.avail_zone
#   associate_public_ip_address = true
#   key_name                    = aws_key_pair.ssh-key.key_name

#   user_data = <<-EOF
# #!/bin/bash
# set -euxo pipefail

# yum update -y
# yum install -y docker

# systemctl enable docker
# systemctl start docker

# usermod -aG docker ec2-user

# docker run -d \
#   --name nginx \
#   --restart unless-stopped \
#   -p 8080:80 \
#   nginx:latest
# EOF

#   tags = {
#     Name = "${var.env_prefix}-server"
#   }
# }


# #  11- install the ec2 with script that install docker and run a container
# resource "aws_instance" "myapp-server" {
#   ami                         = data.aws_ami.latest-amazon-linux-image.id
#   instance_type               = var.instance_type
#   subnet_id                   = aws_subnet.myapp-subnet-1.id
#   vpc_security_group_ids      = [aws_security_group.myapp-sg.id]
#   availability_zone           = var.avail_zone
#   associate_public_ip_address = true
#   key_name                    = aws_key_pair.ssh-key.key_name

#   user_data = file("entry-script.sh")

#   tags = {
#     Name = "${var.env_prefix}-server"
#   }
# }

#  12- using provisioner
resource "aws_instance" "myapp-server" {
  ami                         = data.aws_ami.latest-amazon-linux-image.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.myapp-subnet-1.id
  vpc_security_group_ids      = [aws_security_group.myapp-sg.id]
  availability_zone           = var.avail_zone
  associate_public_ip_address = true
  key_name                    = aws_key_pair.ssh-key.key_name

  connection {
    type        = "ssh"
    host        = self.public_ip
    user        = "ec2-user"
    private_key = file(var.private_key_location)
  }

  provisioner "file" {
    source      = "entry-script.sh"
    destination = "/home/ec2-user/entry-script-on-ec2.sh"
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/ec2-user/entry-script-on-ec2.sh",
      "/home/ec2-user/entry-script-on-ec2.sh"
    ]
  }

  provisioner "local-exec" {
    command = "echo ${self.public_ip} > output.txt"
  }

  tags = {
    Name = "${var.env_prefix}-server"
  }
}