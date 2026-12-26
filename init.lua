--[[
    USSI - Universal SaveInstance
    Main Loader
    Version: 1.0.0
]]

local USSI = {}

USSI.Version = "1.0.0"
USSI.Loaded = false

--------------------------------------------------
-- MODULE LOADER
--------------------------------------------------

local function loadModule(filename)
    assert(type(readfile) == "function", "readfile unavailable")
    assert(type(loadstring) == "function", "loadstring unavailable")

    local source = readfile(filename)
    local compiler, compileError = loadstring(source)

    assert(compiler, compileError or "Compilation failed")

    local success, result = pcall(compiler)

    assert(success, result)

    return result
end

--------------------------------------------------
-- LOAD MODULES
--------------------------------------------------

local success, result = pcall(function()
    return {
        Serializer = loadModule("USSI.lua"),
        Importer = loadModule("Importer.lua"),
        XmlWriter = loadModule("XmlWriter.lua")
    }
end)

if not success then
    error("[USSI] Module loading failed: " .. tostring(result))
end

USSI.Serializer = result.Serializer
USSI.Importer = result.Importer
USSI.XmlWriter = result.XmlWriter

--------------------------------------------------
-- EXPORT JSON
--------------------------------------------------

function USSI.ExportJSON(root, filename)
    return USSI.Serializer.ExportJSON(root, filename)
end

--------------------------------------------------
-- EXPORT RBXLX
--------------------------------------------------

function USSI.ExportRBXLX(root, filename)
    local success, project = pcall(function()
        return USSI.Serializer.Serialize(root)
    end)

    if not success then
        return false, tostring(project)
    end

    return USSI.XmlWriter.Export(project, filename)
end

--------------------------------------------------
-- IMPORT PROJECT
--------------------------------------------------

function USSI.ImportJSON(json, parent)
    return USSI.Importer.ImportJSON(json, parent)
end

function USSI.ImportFile(path, parent)
    return USSI.Importer.ImportFile(path, parent)
end

--------------------------------------------------
-- INFORMATION
--------------------------------------------------

function USSI.GetInfo()
    return {
        Name = "Universal SaveInstance",
        Version = USSI.Version,
        Loaded = USSI.Loaded,
        Modules = {
            "Serializer",
            "Importer",
            "XmlWriter"
        }
    }
end

--------------------------------------------------
-- INITIALIZATION
--------------------------------------------------

USSI.Loaded = true

print("--------------------------------")
print(" USSI - Universal SaveInstance")
print(" Version: " .. USSI.Version)
print(" Status: Loaded")
print("--------------------------------")

return USSI
