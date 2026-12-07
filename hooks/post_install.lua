function PLUGIN:PostInstall(ctx)
    local file = require("file")
    local release = require("release")
    local filename = release.artifact_name(ctx.runtimeVersion, release.platform())
    local source = file.join_path(ctx.rootPath, filename)
    local destination = file.join_path(ctx.rootPath, "bin", "redis-cli")
    if not file.exists(source) then
        error("Downloaded Redis CLI binary not found: " .. source)
    end
    file.move(source, destination)
end
