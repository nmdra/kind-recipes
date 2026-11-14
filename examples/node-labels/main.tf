module "cluster" {
  source = "git::https://github.com/nmdra/kind-cluster-terraform.git//modules/kind-cluster?ref=main"

  kind_cluster_name        = "example-node-labels"
  kind_cluster_config_path = pathexpand("~/.kube/kind-example-node-labels")

  kubeadm_config_patches = [
    <<-YAML
    apiVersion: kubeadm.k8s.io/v1beta4
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        - name: node-labels
          value: "example-profile=development"
    YAML
    ,
    <<-YAML
    apiVersion: kubeadm.k8s.io/v1beta4
    kind: JoinConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        - name: node-labels
          value: "example-profile=development"
    YAML
  ]
}
