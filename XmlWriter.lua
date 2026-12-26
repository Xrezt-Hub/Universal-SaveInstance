--[[
    USSI - Universal SaveInstance
    Module: XmlWriter
    Version: 1.0.0

    Exports supported USSI data as Roblox XML.
]]

local XmlWriter = {}

--------------------------------------------------
-- XML UTILITIES
--------------------------------------------------

local function escapeXML(value)
    value = tostring(value)

    value = value:gsub("&", "&amp;")
    value = value:gsub("<", "&lt;")
    value = value:gsub(">", "&gt;")
    value = value:gsub('"', "&quot;")
    value = value:gsub("'", "&apos;")

    return value
end

local function formatNumber(number)
    return string.format("%.6f", number)
end

--------------------------------------------------
-- PROPERTY WRITERS
--------------------------------------------------

local function writeProperty(name, tag, value)
    return string.format(
        '<%s name="%s">%s</%s>',
        tag,
        escapeXML(name),
        value,
        tag
    )
end

local function writeString(name, value)
    return writeProperty(name, "string", escapeXML(value))
end

local function writeBool(name, value)
    return writeProperty(name, "bool", tostring(value))
end

local function writeFloat(name, value)
    return writeProperty(name, "float", formatNumber(value))
end

local function writeVector3(name, value)
    return writeProperty(
        name,
        "Vector3",
        string.format(
            "<X>%s</X><Y>%s</Y><Z>%s</Z>",
            formatNumber(value.X),
            formatNumber(value.Y),
            formatNumber(value.Z)
        )
    )
end

local function writeColor3(name, value)
    return writeProperty(
        name,
        "Color3",
        string.format(
            "<R>%s</R><G>%s</G><B>%s</B>",
            formatNumber(value.R),
            formatNumber(value.G),
            formatNumber(value.B)
        )
    )
end

--------------------------------------------------
-- PROPERTY CONVERSION
--------------------------------------------------

local function serializeProperties(properties)
    local output = {}

    local name = properties.Name or "Instance"
    table.insert(output, writeString("Name", name))

    local anchored = properties.Anchored
    if type(anchored) == "boolean" then
        table.insert(output, writeBool("Anchored", anchored))
    end

    local collide = properties.CanCollide
    if type(collide) == "boolean" then
        table.insert(output, writeBool("CanCollide", collide))
    end

    local transparency = properties.Transparency
    if type(transparency) == "number" then
        table.insert(
            output,
            writeFloat("Transparency", transparency)
        )
    end

    local size = properties.Size
    if type(size) == "table" and size.__type == "Vector3" then
        table.insert(output, writeVector3("Size", size))
    end

    local color = properties.Color
    if type(color) == "table" and color.__type == "Color3" then
        table.insert(output, writeColor3("Color", color))
    end

    return table.concat(output, "\n")
end

--------------------------------------------------
-- INSTANCE CONVERSION
--------------------------------------------------

local SupportedClasses = {
    Folder = true,
    Model = true,
    Part = true,
    SpawnLocation = true
}

local function serializeInstance(data)
    if type(data) ~= "table" then
        return ""
    end

    local className = data.ClassName

    if not SupportedClasses[className] then
        return ""
    end

    local properties = serializeProperties(
        data.Properties or {}
    )

    local children = {}

    for _, child in ipairs(data.Children or {}) do
        table.insert(children, serializeInstance(child))
    end

    return string.format(
        '<Item class="%s" referent="RBXUSSI">\n' ..
        '<Properties>\n%s\n</Properties>\n%s\n</Item>',
        escapeXML(className),
        properties,
        table.concat(children, "\n")
    )
end

--------------------------------------------------
-- PUBLIC API
--------------------------------------------------

function XmlWriter.Encode(project)
    assert(type(project) == "table", "Expected project table")
    assert(project.Format == "USSI", "Invalid USSI project")

    local root = serializeInstance(project.Root)

    return '<?xml version="1.0" encoding="utf-8"?>\n' ..
        '<roblox version="4">\n' ..
        root ..
        '\n</roblox>'
end

function XmlWriter.Export(project, filename)
    assert(type(writefile) == "function", "writefile unavailable")

    local success, xml = pcall(function()
        return XmlWriter.Encode(project)
    end)

    if not success then
        return false, tostring(xml)
    end

    local path = "USSI/Projects/" .. filename .. ".rbxlx"

    local saved, err = pcall(function()
        writefile(path, xml)
    end)

    return saved, saved and path or tostring(err)
end

print("[USSI] XmlWriter loaded")

return XmlWriter
