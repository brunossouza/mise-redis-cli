function PLUGIN:PreInstall(ctx)
    local http = require("http")
    local release = require("release")
    if not release.version_parts(ctx.version) then
        error("Invalid Redis CLI version: " .. ctx.version)
    end
    local url = release.artifact_url(ctx.version, release.platform())
    local response = http.get({ url = url .. ".sha256" })
    if response.status_code ~= 200 then
        error("Failed to fetch Redis CLI checksum: HTTP " .. response.status_code .. " (" .. url .. ")")
    end
    local digest = response.body:match("^%s*(%x+)")
    if not digest or #digest ~= 64 then
        error("Invalid Redis CLI SHA-256 checksum for " .. url)
    end
    return { version = ctx.version, url = url, sha256 = digest }
end
