package.path = "./lib/?.lua;" .. package.path

local requests = {}
local pages = {}
local statuses = {}
local platform_statuses = {}
local stable = "8.8.0"
local checksum = string.rep("a", 64)
local tags_status = 200
local checksum_status = 200
local command_failure = false

package.preload.http = function()
    return {
        get = function(request)
            table.insert(requests, request.url)
            if request.url:match("/stable$") then
                return { status_code = 200, body = stable }
            end
            local page = request.url:match("page=(%d+)$")
            if page then
                return { status_code = tags_status, body = page }
            end
            return { status_code = checksum_status, body = checksum .. "  redis-cli\n" }
        end,
        head = function(request)
            table.insert(requests, request.url)
            local version = request.url:match("/redis%-cli/([^/]+)/")
            local platform = request.url:match("%-([a-z]+%-%w+)$")
            return { status_code = platform_statuses[version .. "/" .. platform] or statuses[version] or 404 }
        end,
    }
end
package.preload.json = function()
    return {
        decode = function(body)
            return pages[tonumber(body)]
        end,
    }
end
package.preload.cmd = function()
    return {
        exec = function(_, options)
            if command_failure then
                error("curl failed")
            end
            local output = {}
            for version in options.env.REDIS_CLI_CANDIDATES:gmatch("[^\n]+") do
                table.insert(requests, "redis-cli-" .. version .. "-" .. options.env.REDIS_CLI_PLATFORM)
                local status = platform_statuses[version .. "/" .. options.env.REDIS_CLI_PLATFORM] or statuses[version]
                table.insert(output, version .. " " .. (status or 404))
            end
            return table.concat(output, "\n")
        end,
    }
end

RUNTIME = { osType = "linux", archType = "amd64" }
PLUGIN = {}
dofile("hooks/available.lua")
dofile("hooks/pre_install.lua")
local release = require("release")

local function fails(fn, message)
    local ok, err = pcall(fn)
    assert(not ok and tostring(err):find(message, 1, true), tostring(err))
end

pages[1] = {}
for _ = 1, 100 do
    table.insert(pages[1], { name = "8.10.0" })
end
pages[2] = {
    { name = "8.10-rc1" },
    { name = "8.12.0" },
    { name = "not-a-version" },
}
statuses = { ["8.8.0"] = 200, ["8.10.0"] = 200, ["8.10-rc1"] = 200, ["8.12.0"] = 403 }
local versions = PLUGIN:Available({ args = {} })
assert(#versions == 3)
assert(versions[1].version == "8.10.0")
assert(versions[2].version == "8.10-rc1")
assert(versions[3].version == "8.8.0")
assert(table.concat(requests, "\n"):find("redis-cli-8.10.0-linux-amd64", 1, true))
assert(table.concat(requests, "\n"):find("page=2", 1, true))

RUNTIME.osType, RUNTIME.archType = "darwin", "arm64"
platform_statuses["8.10.0/darwin-arm64"] = 404
platform_statuses["8.12.0/darwin-arm64"] = 200
versions = PLUGIN:Available({ args = {} })
assert(#versions == 3)
assert(versions[1].version == "8.12.0")
assert(versions[2].version == "8.10-rc1")
assert(versions[3].version == "8.8.0")
local install = PLUGIN:PreInstall({ version = "8.8.0", args = {} })
assert(install.url == release.base_url .. "/8.8.0/redis-cli-8.8.0-darwin-arm64")
assert(install.sha256 == checksum)
fails(function()
    PLUGIN:PreInstall({ version = "../8.8.0", args = {} })
end, "Invalid Redis CLI version")
checksum = "bad"
fails(function()
    PLUGIN:PreInstall({ version = "8.8.0", args = {} })
end, "Invalid Redis CLI SHA-256")
checksum_status = 404
fails(function()
    PLUGIN:PreInstall({ version = "8.8.0", args = {} })
end, "HTTP 404")
RUNTIME.osType = "windows"
fails(function()
    release.platform()
end, "Unsupported Redis CLI operating system")
RUNTIME.osType, RUNTIME.archType = "linux", "riscv64"
fails(function()
    release.platform()
end, "Unsupported Redis CLI architecture")
RUNTIME.archType = "amd64"
statuses["8.8.0"] = 403
fails(function()
    PLUGIN:Available({ args = {} })
end, "stable artifact is unavailable")
statuses["8.8.0"], statuses["8.10.0"] = 200, 500
fails(function()
    PLUGIN:Available({ args = {} })
end, "HTTP 500")
statuses["8.10.0"] = 200
tags_status = 403
fails(function()
    PLUGIN:Available({ args = {} })
end, "Failed to fetch Redis tags: HTTP 403")
tags_status = 200
command_failure = true
fails(function()
    PLUGIN:Available({ args = {} })
end, "curl failed")
print("Hook tests passed")
