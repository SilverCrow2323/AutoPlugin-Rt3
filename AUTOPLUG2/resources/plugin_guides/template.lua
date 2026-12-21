-- Copy this file and rename it to match the plugin path without extension.
-- Example: repatch.skprx -> repatch.lua
return {
	title = "Plugin name — user guide",
	subtitle = "Scope, supported firmware and prerequisites.",
	sections = {
		{
			heading = "Before you begin",
			text = "Describe prerequisites, compatibility and known conflicts."
		},
		{
			heading = "Install destinations",
			text = "Explain where each file is installed and why.",
			table = {
				columns = {"Section", "File", "Purpose"},
				rows = {
					{"KERNEL", "plugin.skprx", "Kernel module"},
					{"main", "plugin.suprx", "User interface module"}
				}
			}
		},
		{
			heading = "Configuration",
			text = "Describe the recommended configuration and how to verify it.",
			chart = {
				title = "Optional illustrative chart",
				values = {
					{label = "A", value = 3},
					{label = "B", value = 7}
				}
			}
		},
		{
			heading = "Screenshot",
			text = "Add a local image only when it clarifies a step.",
			image = "plugin-screen.png",
			caption = "What the user should notice in this screenshot."
		},
		{
			heading = "Uninstall and recovery",
			text = "Explain safe removal, remaining files and recovery steps."
		}
	}
}
