# Karpenter v1 controller permissions, attached alongside the module's v0.33-v0.37 policy.
# terraform-aws-modules/eks//modules/karpenter only gained a v1 toggle in 20.24 (which caps the aws provider < 6)
# and dropped the v0.x policy in 21.x, so the v1 statements are ported from 20.37.2 policy.tf.
# Additive on purpose: the union works for both v0.37.x and v1.0.x, which keeps the migration rollback-safe.
# https://karpenter.sh/v1.0/upgrading/v1-migration/
# Read actions from the v1.14 cloudformation.yaml on top (ListInstanceProfiles since 1.7,
# DescribeInstanceStatus since 1.12); still valid for v1.0.x. Opt-in arc-zonal-shift is left out.
# https://karpenter.sh/v1.14/upgrading/upgrade-guide/

locals {
  karpenter_v1_cluster_name  = aws_eks_cluster.eks.id
  karpenter_v1_region        = data.aws_region.current.region
  karpenter_v1_account_id    = data.aws_caller_identity.current.account_id
  create_karpenter_v1_policy = var.enable_karpenter_creation && var.karpenter_enable_v1_permissions
}

data "aws_iam_policy_document" "karpenter_v1" {
  count = local.create_karpenter_v1_policy ? 1 : 0

  statement {
    sid = "AllowScopedEC2InstanceAccessActions"
    resources = [
      "arn:aws:ec2:${local.karpenter_v1_region}::image/*",
      "arn:aws:ec2:${local.karpenter_v1_region}::snapshot/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:security-group/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:subnet/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:capacity-reservation/*",
    ]
    actions = ["ec2:RunInstances", "ec2:CreateFleet"]
  }

  statement {
    sid       = "AllowScopedEC2LaunchTemplateAccessActions"
    resources = ["arn:aws:ec2:${local.karpenter_v1_region}:*:launch-template/*"]
    actions   = ["ec2:RunInstances", "ec2:CreateFleet"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringLike"
      variable = "aws:ResourceTag/karpenter.sh/nodepool"
      values   = ["*"]
    }
  }

  statement {
    sid = "AllowScopedEC2InstanceActionsWithTags"
    resources = [
      "arn:aws:ec2:${local.karpenter_v1_region}:*:fleet/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:instance/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:volume/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:network-interface/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:launch-template/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:spot-instances-request/*",
    ]
    actions = ["ec2:RunInstances", "ec2:CreateFleet", "ec2:CreateLaunchTemplate"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/eks:eks-cluster-name"
      values   = [local.karpenter_v1_cluster_name]
    }
    condition {
      test     = "StringLike"
      variable = "aws:RequestTag/karpenter.sh/nodepool"
      values   = ["*"]
    }
  }

  statement {
    sid = "AllowScopedResourceCreationTagging"
    resources = [
      "arn:aws:ec2:${local.karpenter_v1_region}:*:fleet/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:instance/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:volume/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:network-interface/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:launch-template/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:spot-instances-request/*",
    ]
    actions = ["ec2:CreateTags"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/eks:eks-cluster-name"
      values   = [local.karpenter_v1_cluster_name]
    }
    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values   = ["RunInstances", "CreateFleet", "CreateLaunchTemplate"]
    }
    condition {
      test     = "StringLike"
      variable = "aws:RequestTag/karpenter.sh/nodepool"
      values   = ["*"]
    }
  }

  statement {
    sid       = "AllowScopedResourceTagging"
    resources = ["arn:aws:ec2:${local.karpenter_v1_region}:*:instance/*"]
    actions   = ["ec2:CreateTags"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringLike"
      variable = "aws:ResourceTag/karpenter.sh/nodepool"
      values   = ["*"]
    }
    condition {
      test     = "StringEqualsIfExists"
      variable = "aws:RequestTag/eks:eks-cluster-name"
      values   = [local.karpenter_v1_cluster_name]
    }
    condition {
      test     = "ForAllValues:StringEquals"
      variable = "aws:TagKeys"
      values   = ["eks:eks-cluster-name", "karpenter.sh/nodeclaim", "Name"]
    }
  }

  statement {
    sid = "AllowScopedDeletion"
    resources = [
      "arn:aws:ec2:${local.karpenter_v1_region}:*:instance/*",
      "arn:aws:ec2:${local.karpenter_v1_region}:*:launch-template/*",
    ]
    actions = ["ec2:TerminateInstances", "ec2:DeleteLaunchTemplate"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringLike"
      variable = "aws:ResourceTag/karpenter.sh/nodepool"
      values   = ["*"]
    }
  }

  statement {
    sid       = "AllowRegionalReadActions"
    resources = ["*"]
    actions = [
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeCapacityReservations",
      "ec2:DescribeImages",
      "ec2:DescribeInstances",
      "ec2:DescribeInstanceStatus",
      "ec2:DescribeInstanceTypeOfferings",
      "ec2:DescribeInstanceTypes",
      "ec2:DescribeLaunchTemplates",
      "ec2:DescribePlacementGroups",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSpotPriceHistory",
      "ec2:DescribeSubnets",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [local.karpenter_v1_region]
    }
  }

  statement {
    sid       = "AllowSSMReadActions"
    resources = ["arn:aws:ssm:${local.karpenter_v1_region}::parameter/aws/service/*"]
    actions   = ["ssm:GetParameter"]
  }

  statement {
    sid       = "AllowPricingReadActions"
    resources = ["*"]
    actions   = ["pricing:GetProducts"]
  }

  statement {
    sid       = "AllowUnscopedInstanceProfileListAction"
    resources = ["*"]
    actions   = ["iam:ListInstanceProfiles"]
  }

  statement {
    sid       = "AllowInterruptionQueueActions"
    resources = [module.karpenter[0].queue_arn]
    actions   = ["sqs:DeleteMessage", "sqs:GetQueueUrl", "sqs:ReceiveMessage"]
  }

  statement {
    sid       = "AllowPassingInstanceRole"
    resources = [module.karpenter[0].node_iam_role_arn]
    actions   = ["iam:PassRole"]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ec2.amazonaws.com"]
    }
  }

  statement {
    sid       = "AllowScopedInstanceProfileCreationActions"
    resources = ["arn:aws:iam::${local.karpenter_v1_account_id}:instance-profile/*"]
    actions   = ["iam:CreateInstanceProfile"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/eks:eks-cluster-name"
      values   = [local.karpenter_v1_cluster_name]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/topology.kubernetes.io/region"
      values   = [local.karpenter_v1_region]
    }
    condition {
      test     = "StringLike"
      variable = "aws:RequestTag/karpenter.k8s.aws/ec2nodeclass"
      values   = ["*"]
    }
  }

  statement {
    sid       = "AllowScopedInstanceProfileTagActions"
    resources = ["arn:aws:iam::${local.karpenter_v1_account_id}:instance-profile/*"]
    actions   = ["iam:TagInstanceProfile"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/topology.kubernetes.io/region"
      values   = [local.karpenter_v1_region]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/eks:eks-cluster-name"
      values   = [local.karpenter_v1_cluster_name]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/topology.kubernetes.io/region"
      values   = [local.karpenter_v1_region]
    }
    condition {
      test     = "StringLike"
      variable = "aws:ResourceTag/karpenter.k8s.aws/ec2nodeclass"
      values   = ["*"]
    }
    condition {
      test     = "StringLike"
      variable = "aws:RequestTag/karpenter.k8s.aws/ec2nodeclass"
      values   = ["*"]
    }
  }

  statement {
    sid       = "AllowScopedInstanceProfileActions"
    resources = ["arn:aws:iam::${local.karpenter_v1_account_id}:instance-profile/*"]
    actions   = ["iam:AddRoleToInstanceProfile", "iam:RemoveRoleFromInstanceProfile", "iam:DeleteInstanceProfile"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/kubernetes.io/cluster/${local.karpenter_v1_cluster_name}"
      values   = ["owned"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/topology.kubernetes.io/region"
      values   = [local.karpenter_v1_region]
    }
    condition {
      test     = "StringLike"
      variable = "aws:ResourceTag/karpenter.k8s.aws/ec2nodeclass"
      values   = ["*"]
    }
  }

  statement {
    sid       = "AllowInstanceProfileReadActions"
    resources = ["arn:aws:iam::${local.karpenter_v1_account_id}:instance-profile/*"]
    actions   = ["iam:GetInstanceProfile"]
  }

  statement {
    sid       = "AllowAPIServerEndpointDiscovery"
    resources = ["arn:aws:eks:${local.karpenter_v1_region}:${local.karpenter_v1_account_id}:cluster/${local.karpenter_v1_cluster_name}"]
    actions   = ["eks:DescribeCluster"]
  }
}

resource "aws_iam_policy" "karpenter_v1" {
  count = local.create_karpenter_v1_policy ? 1 : 0

  name_prefix = "KarpenterControllerV1TF-${var.karpenter_role_name_extension}-"
  description = "Karpenter v1 controller permissions for ${local.karpenter_v1_cluster_name}"
  policy      = data.aws_iam_policy_document.karpenter_v1[0].json
}

resource "aws_iam_role_policy_attachment" "karpenter_v1" {
  count = local.create_karpenter_v1_policy ? 1 : 0

  role       = module.karpenter[0].iam_role_name
  policy_arn = aws_iam_policy.karpenter_v1[0].arn
}
