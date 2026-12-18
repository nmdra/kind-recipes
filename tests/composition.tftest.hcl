# One daemon-wide controller serves two independently named child clusters.
mock_provider "kind" {
}
mock_provider "random" {}
mock_provider "docker" {}

run "two_clusters_one_controller" {
  command = plan
  module {
    source = "./tests/fixtures/composition"
  }
  override_resource {
    target          = module.clusters["alpha"].kind_cluster.default
    values          = { context_name = "kind-composition-alpha" }
  }
  override_resource {
    target          = module.clusters["beta"].kind_cluster.default
    values          = { context_name = "kind-composition-beta" }
  }

  assert {
    condition     = output.contexts.alpha == "kind-composition-alpha" && output.contexts.beta == "kind-composition-beta"
    error_message = "Each child must expose its canonical provider context."
  }
  assert {
    condition     = output.names.alpha == "composition-alpha" && output.names.beta == "composition-beta"
    error_message = "for_each instances must keep distinct names."
  }
  assert {
    condition     = output.paths.alpha == "/tmp/kind-composition-alpha" && output.paths.beta == "/tmp/kind-composition-beta"
    error_message = "for_each instances must keep distinct kubeconfig paths."
  }
}
