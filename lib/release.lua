local M = {}

M.base_url = "https://packages.redis.io/redis-cli"

function M.platform()
    local os_name = RUNTIME.osType
    local arch = RUNTIME.archType
    if os_name ~= "linux" and os_name ~= "darwin" then
        error("Unsupported Redis CLI operating system: " .. os_name)
    end
    if arch ~= "amd64" and arch ~= "arm64" then
        error("Unsupported Redis CLI architecture: " .. arch)
    end
    return os_name .. "-" .. arch
end

function M.version_parts(version)
    local major, minor, patch = version:match("^(%d+)%.(%d+)%.(%d+)$")
    if major then
        return { tonumber(major), tonumber(minor), tonumber(patch), 1, 0 }
    end
    local rc
    major, minor, rc = version:match("^(%d+)%.(%d+)%-rc(%d+)$")
    if major then
        return { tonumber(major), tonumber(minor), 0, 0, tonumber(rc) }
    end
    major, minor, patch, rc = version:match("^(%d+)%.(%d+)%.(%d+)%-rc(%d+)$")
    if major then
        return { tonumber(major), tonumber(minor), tonumber(patch), 0, tonumber(rc) }
    end
end

function M.newer_first(a, b)
    local left, right = M.version_parts(a), M.version_parts(b)
    for i = 1, 5 do
        if left[i] ~= right[i] then
            return left[i] > right[i]
        end
    end
    return a > b
end

function M.artifact_name(version, platform)
    return "redis-cli-" .. version .. "-" .. platform
end

function M.artifact_url(version, platform)
    return M.base_url .. "/" .. version .. "/" .. M.artifact_name(version, platform)
end

function M.artifact_exists(version, platform)
    local response = require("http").head({ url = M.artifact_url(version, platform) })
    if response.status_code == 200 then
        return true
    end
    if response.status_code == 403 or response.status_code == 404 then
        return false
    end
    error("Failed to check Redis CLI " .. version .. ": HTTP " .. response.status_code)
end

function M.available_artifacts(versions, platform)
    if #versions == 0 then
        return {}
    end
    local cmd = require("cmd")
    local output = cmd.exec(
        [[printf '%s\n' "$REDIS_CLI_CANDIDATES" | xargs -P 32 -n 1 sh -c '
version=$1
url="https://packages.redis.io/redis-cli/$version/redis-cli-$version-$REDIS_CLI_PLATFORM"
status=$(curl --silent --show-error --location --head --output /dev/null --write-out "%{http_code}" --max-time 10 "$url") || exit 1
printf "%s %s\n" "$version" "$status"
' sh]],
        { env = { REDIS_CLI_CANDIDATES = table.concat(versions, "\n"), REDIS_CLI_PLATFORM = platform } }
    )
    local expected = {}
    for _, version in ipairs(versions) do
        expected[version] = true
    end
    local found = {}
    for line in output:gmatch("[^\r\n]+") do
        local version, status = line:match("^(%S+) (%d%d%d)$")
        if not version or not expected[version] then
            error("Invalid Redis CLI artifact check result: " .. line)
        end
        expected[version] = nil
        if status == "200" then
            table.insert(found, version)
        elseif status ~= "403" and status ~= "404" then
            error("Failed to check Redis CLI " .. version .. ": HTTP " .. status)
        end
    end
    if next(expected) then
        error("Incomplete Redis CLI artifact checks")
    end
    return found
end

return M
