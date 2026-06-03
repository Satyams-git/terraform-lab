data "aws_caller_identity" "current" {}

module "eks" {
 source = "terraform-aws-modules/eks/aws"
 version = "~> 20.0.0"    

cluster_name    = var.cluster_name
cluster_version = var.cluster_version

vpc_id     = module.vpc.vpc_id
subnet_ids = module.vpc.private_subnets

enable_irsa = true

cluster_endpoint_public_access = true
cluster_endpoint_private_access = true
cluster_endpoint_public_access_cidrs = ["0.0.0.0/0"]

eks_managed_node_groups = {
    workers = {
        instance_types = [var.node_group.instance_type]
        desired_capacity = var.node_group.desired_size
        min_capacity = var.node_group.min_size
        max_capacity = var.node_group.max_size
        capacity_type = var.node_group.capacity_type
    }
}
cluster_addons = {
    coredns = { most_recent = true }
    kube-proxy = { most_recent = true }
    vpc-cni = { most_recent = true }
    }

    tags = {
        Environment = "dev"
        ManagedBy = "Terraform"
    }

}