resource "aws_db_subnet_group" "this" {
  name_prefix = "${var.project}-"
  subnet_ids  = var.private_subnet_ids
}

resource "aws_security_group" "db" {
  name_prefix = "${var.project}-db-"
  description = "DB: 3306 from app SG only"
  vpc_id      = var.vpc_id

  ingress {
    description     = "MySQL from app"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [var.app_sg_id]
  }

  lifecycle { create_before_destroy = true }
}

resource "aws_db_instance" "this" {
  identifier_prefix = "${var.project}-"
  engine            = "mysql"
  engine_version    = var.engine_version
  instance_class    = var.instance_class
  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = "todo_app"
  username = "app"
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "Mon:04:00-Mon:05:00"

  # Easier teardown for the dev profile; flip both for production.
  skip_final_snapshot = true
  deletion_protection = false
  apply_immediately   = true

  performance_insights_enabled = false
  monitoring_interval          = 0
}
