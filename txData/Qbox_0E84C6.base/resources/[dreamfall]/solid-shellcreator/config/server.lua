ServerConfig = {}

ServerConfig.Webhook = '' -- Discord webhook for shell logs, leave empty to only print them in the console.

ServerConfig.WebhookActions = {
    create = true,
    delete = true,
    publish = true,
    restore = true,
    import = true,
    teleporter = true,
    bake = true,
    template = true,
    community = true,
}

ServerConfig.KeepVersions = 25 -- Saved versions kept per shell (autosaves, manual saves and publishes).

ServerConfig.AutosaveVersionMinutes = 10 -- An autosave is also kept as a version this often.

ServerConfig.RateLimit = 120 -- Milliseconds between two editor requests of the same kind from one admin.
