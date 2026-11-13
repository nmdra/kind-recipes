# One daemon-wide controller serves two independently named child clusters.
mock_provider "kind" { override_during = plan }
mock_provider "random" {}
mock_provider "docker" {}
run "two_clusters_one_controller" {
  command = plan
  module { source = "./test/fixtures/composition" }
  override_resource {
    override_during = plan
    target          = module.clusters["alpha"].kind_cluster.default
    values          = { context_name = "kind-composition-alpha" }
  }
  override_resource {
    override_during = plan
    target          = module.clusters["beta"].kind_cluster.default
    values          = { context_name = "kind-composition-beta" }
  }
  assert {
    condition     = output.contexts.alpha == "kind-composition-alpha" && output.contexts.beta == "kind-composition-beta"
    error_message = "Each child must expose its canonical provider context."
  }
  assert {
    condition     = output.names.alpha == "composition-alpha" && output.names.beta == "composition-beta" && output.paths.alpha == "/tmp/kind-composition-alpha" && output.paths.beta == "/tmp/kind-composition-beta"
    error_message = "for_each instances must keep distinct names and kubeconfig paths."
  }
}
