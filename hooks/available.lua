function PLUGIN:Available(_)
    local http = require("http")
    local json = require("json")
    local release = require("release")
    local platform = release.platform()
    local stable_response = http.get({ url = release.base_url .. "/stable" })
    if stable_response.status_code ~= 200 then
        error("Failed to fetch Redis CLI stable version: HTTP " .. stable_response.status_code)
    end
    local stable = stable_response.body:match("^%s*(%S+)%s*$")
    if not stable or not release.version_parts(stable) then
        error("Invalid Redis CLI stable version")
    end

    local candidates = { [stable] = true }
    local page = 1
    while true do
        local response = http.get({
            url = "https://api.github.com/repos/redis/redis/tags?per_page=100&page=" .. page,
        })
        if response.status_code ~= 200 then
            error("Failed to fetch Redis tags: HTTP " .. response.status_code)
        end
        local tags = json.decode(response.body)
        if type(tags) ~= "table" then
            error("Invalid Redis tags response")
        end
        for _, tag in ipairs(tags) do
            if type(tag.name) ~= "string" then
                error("Invalid Redis tag in response")
            end
            if release.version_parts(tag.name) then
                candidates[tag.name] = true
            end
        end
        if #tags < 100 then
            break
        end
        page = page + 1
    end

    -- Check the stable artifact first so a general access problem fails visibly.
    if not release.artifact_exists(stable, platform) then
        error("Redis CLI stable artifact is unavailable for " .. platform)
    end
    local remaining = {}
    for version in pairs(candidates) do
        if version ~= stable then
            table.insert(remaining, version)
        end
    end
    local versions = { stable }
    for _, version in ipairs(release.available_artifacts(remaining, platform)) do
        table.insert(versions, version)
    end
    table.sort(versions, release.newer_first)
    local result = {}
    for _, version in ipairs(versions) do
        table.insert(result, { version = version })
    end
    return result
end
