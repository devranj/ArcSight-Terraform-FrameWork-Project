provider "aws" {

    region = var.Region

}


resource "aws_vpc" "loadbalancer" {

    cidr_block = var.cidr

    tags = {

       Name = "loadbalancer_VPC"
    
    }
  
}

resource "aws_subnet" "public_subnet_1" {

    vpc_id = aws_vpc.loadbalancer.id
    availability_zone = "us-west-2a"

    cidr_block = "10.0.0.0/24"

    tags = {

      Name = "Public_Subnet_1"
    
    }
  
}

resource "aws_subnet" "public_subnet_2" {

    vpc_id = aws_vpc.loadbalancer.id
    availability_zone = "us-west-2b"

    cidr_block = "10.0.1.0/24"

    tags = {

      Name = "Public_Subnet_2"

    }
  
}

resource "aws_internet_gateway" "IG" {

    vpc_id = aws_vpc.loadbalancer.id

    tags = {

      Name = "Internet_Gateway"
    
    }
  
}

resource "aws_route_table" "public_route_Table" {

    vpc_id = aws_vpc.loadbalancer.id

    tags = {

      Name = "Public_Route_Table"
    
    }
  
}

resource "aws_route" "publicRoute" {

    gateway_id = aws_internet_gateway.IG.id
    route_table_id = aws_route_table.public_route_Table.id
    
    destination_cidr_block = "0.0.0.0/0"
  
}

resource "aws_route_table_association" "public_subnet_association" {

    route_table_id = aws_route_table.public_route_Table.id
    subnet_id = aws_subnet.public_subnet_1.id 

}

resource "aws_route_table_association" "public_subnet_association_2" {

    route_table_id = aws_route_table.public_route_Table.id
    subnet_id = aws_subnet.public_subnet_2.id
  
}

resource "aws_security_group" "SG" {

    vpc_id = aws_vpc.loadbalancer.id

    tags = {

      Name = "Security_Group_LoadBalancer"
    
    }  
}

resource "aws_security_group_rule" "Inbound" {

    security_group_id = aws_security_group.SG.id
    type = "ingress"
    to_port = "22"
    from_port = "22"
    protocol = "tcp"
    description = "Allow ssh traffic"
    cidr_blocks = ["0.0.0.0/0"]

}

resource "aws_security_group_rule" "Inbound_2" {

    security_group_id = aws_security_group.SG.id
    type = "ingress"
    to_port = "80"
    from_port = "80"
    protocol = "tcp"
    description = "Allow http traffic"
    cidr_blocks = ["0.0.0.0/0"]
  
}

resource "aws_security_group_rule" "Outbound" {

    security_group_id = aws_security_group.SG.id
    type = "egress"
    to_port = "0"
    from_port = "0"
    protocol = "-1"
    description = "Outbound traffic"
    cidr_blocks = ["0.0.0.0/0"]
  
}

resource "aws_instance" "Webserver_1" {

    ami = "ami-05f991c49d264708f"
    subnet_id  = aws_subnet.public_subnet_1.id
    instance_type = "t2.micro"
    vpc_security_group_ids = [aws_security_group.SG.id]
    user_data_base64  = base64encode(file("userdata.sh"))
    associate_public_ip_address = true
    
}

resource "aws_instance" "Webserver_2" {

    ami = "ami-05f991c49d264708f"
    subnet_id = aws_subnet.public_subnet_2.id
    instance_type = "t2.micro"
    vpc_security_group_ids = [aws_security_group.SG.id]
    user_data_base64 = base64encode(file("userdata_2.sh"))
    associate_public_ip_address = true

}


resource "aws_lb" "Applciation_LB" {

    name = "ALB"
    internal = false
    load_balancer_type = "application"

    security_groups = [aws_security_group.SG.id]
    subnets = [aws_subnet.public_subnet_1.id, aws_subnet.public_subnet_2.id]

    tags = {

      name = "application_ALB"
    
    }
  
}

resource "aws_lb_target_group" "TG" {

    name = "alb-TG"
    port = 80
    protocol = "HTTP"
    vpc_id = aws_vpc.loadbalancer.id

    health_check {
      path = "/"
      port = "traffic-port"
    }
  
}


resource "aws_lb_target_group_attachment" "attach1" {

    target_group_arn = aws_lb_target_group.TG.arn
    target_id = aws_instance.Webserver_1.id
    port = 80

}


resource "aws_lb_target_group_attachment" "attach2" {

    target_group_arn = aws_lb_target_group.TG.arn
    target_id = aws_instance.Webserver_2.id
    port = 80
  
}


resource "aws_lb_listener" "Listener" {
    load_balancer_arn = aws_lb.Applciation_LB.arn
    port = 80
    protocol = "HTTP"

    default_action {
      target_group_arn = aws_lb_target_group.TG.arn
      type = "forward"
    }
  
}

