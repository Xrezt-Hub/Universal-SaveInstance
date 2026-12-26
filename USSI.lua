--[[
    USSI - Universal SaveInstance
    Single File Edition | v1.0.1

    Exports an explicitly selected, authorized project model to JSON
    or Roblox XML model format (.rbxmx).
    Executable script instances are intentionally excluded.
]]

local USSI = {
    Name = "Universal SaveInstance",
    Version = "1.0.1",
    Config = {
        MaxDepth = 100,
        MaxInstances = 10000,
        ExportFolder = "USSI"
    }
}

local HttpService = game:GetService("HttpService")

local BlockedClasses = {
    Script = true,
    LocalScript = true,
    ModuleScript = true
}

local Properties = {
    "Name", "Anchored", "CanCollide", "CanTouch", "CanQuery",
    "Transparency", "Reflectance", "Size", "Position", "CFrame",
    "Color", "Orientation", "Text", "TextSize", "TextColor3",
    "BackgroundColor3", "Visible", "Enabled", "Value"
}

local function finite(n)
    return type(n) == "number" and n == n
        and n ~= math.huge and n ~= -math.huge
end

local function encodeValue(value)
    local kind = typeof(value)

    if kind == "string" or kind == "boolean" then
        return value
    elseif kind == "number" then
        return finite(value) and value or nil
    elseif kind == "Vector2" then
        return { __type = kind, X = value.X, Y = value.Y }
    elseif kind == "Vector3" then
        return { __type = kind, X = value.X, Y = value.Y, Z = value.Z }
    elseif kind == "Color3" then
        return { __type = kind, R = value.R, G = value.G, B = value.B }
    elseif kind == "UDim" then
        return { __type = kind, Scale = value.Scale, Offset = value.Offset }
    elseif kind == "UDim2" then
        return {
            __type = kind,
            XScale = value.X.Scale, XOffset = value.X.Offset,
            YScale = value.Y.Scale, YOffset = value.Y.Offset
        }
    elseif kind == "CFrame" then
        return { __type = kind, Components = { value:GetComponents() } }
    end

    return nil
end

local function validFilename(filename)
    return type(filename) == "string"
        and #filename > 0
        and filename:match("^[%w_-]+$") ~= nil
end

local function ensureFolder()
    if type(writefile) ~= "function" then
        return false, "Filesystem write support unavailable"
    end

    if type(isfolder) == "function" and type(makefolder) == "function"
        and not isfolder(USSI.Config.ExportFolder) then
        local ok, err = pcall(makefolder, USSI.Config.ExportFolder)
        if not ok then return false, tostring(err) end
    end

    return true
end

local function writeOutput(path, data)
    local ok, err = pcall(writefile, path, data)
    if not ok then return false, tostring(err) end
    return true, path
end

-- Serializes only the explicitly supplied root and its descendants.
local function serializeInstance(instance, state, depth)
    if depth > USSI.Config.MaxDepth then
        error("Maximum hierarchy depth exceeded")
    end

    if BlockedClasses[instance.ClassName] then
        return nil
    end

    state.Count = state.Count + 1
    if state.Count > USSI.Config.MaxInstances then
        error("Maximum instance count exceeded")
    end

    local result = {
        ClassName = instance.ClassName,
        Name = instance.Name,
        Properties = {},
        Children = {}
    }

    for _, property in ipairs(Properties) do
        local ok, value = pcall(function()
            return instance[property]
        end)
        if ok then
            local encoded = encodeValue(value)
            if encoded ~= nil then
                result.Properties[property] = encoded
            end
        end
    end

    for _, child in ipairs(instance:GetChildren()) do
        local childData = serializeInstance(child, state, depth + 1)
        if childData then
            table.insert(result.Children, childData)
        end
    end

    return result
end

function USSI.Serialize(root)
    assert(typeof(root) == "Instance", "Expected an Instance")

    local state = { Count = 0 }
    local rootData = serializeInstance(root, state, 1)
    if not rootData then
        error("The selected root is an executable script and cannot be exported")
    end

    return {
        Format = "USSI",
        Version = USSI.Version,
        InstanceCount = state.Count, -- fixed: actual serialized count
        Root = rootData
    }
end

-- JSON export
function USSI.Export(root, filename)
    if not validFilename(filename) then
        return false, "Invalid filename; use letters, numbers, _ or -"
    end

    local folderOK, folderError = ensureFolder()
    if not folderOK then return false, folderError end

    local ok, project = pcall(USSI.Serialize, root)
    if not ok then return false, tostring(project) end

    local jsonOK, json = pcall(function()
        return HttpService:JSONEncode(project)
    end)
    if not jsonOK then return false, tostring(json) end

    local path = USSI.Config.ExportFolder .. "/" .. filename .. ".json"
    local saved, result = writeOutput(path, json)
    if not saved then return false, result end

    return true, {
        Path = result,
        Instances = project.InstanceCount,
        Format = "JSON",
        Version = USSI.Version
    }
end

-- Roblox XML model export (.rbxmx)
local function escapeXML(value)
    local s = tostring(value)
    s = s:gsub("&", "&amp;")
    s = s:gsub("<", "&lt;")
    s = s:gsub(">", "&gt;")
    s = s:gsub('"', "&quot;")
    s = s:gsub("'", "&apos;")
    return s
end

local function numberText(n)
    return finite(n) and string.format("%.9g", n) or "0"
end

local function element(tag, name, body)
    return '<' .. tag .. ' name="' .. escapeXML(name) .. '">'
        .. body .. '</' .. tag .. '>'
end

local function scalarXML(name, value)
    local kind = type(value)
    if kind == "string" then
        return element("string", name, escapeXML(value))
    elseif kind == "boolean" then
        return element("bool", name, value and "true" or "false")
    elseif kind == "number" and finite(value) then
        return element("float", name, numberText(value))
    end
    return nil
end

local function vector2XML(name, v)
    return element("Vector2", name,
        "<X>" .. numberText(v.X) .. "</X>"
        .. "<Y>" .. numberText(v.Y) .. "</Y>")
end

local function vector3XML(name, v)
    return element("Vector3", name,
        "<X>" .. numberText(v.X) .. "</X>"
        .. "<Y>" .. numberText(v.Y) .. "</Y>"
        .. "<Z>" .. numberText(v.Z) .. "</Z>")
end

local function color3XML(name, v)
    return element("Color3", name,
        "<R>" .. numberText(v.R) .. "</R>"
        .. "<G>" .. numberText(v.G) .. "</G>"
        .. "<B>" .. numberText(v.B) .. "</B>")
end

local function udimXML(name, v)
    return element("UDim", name,
        "<S>" .. numberText(v.Scale) .. "</S>"
        .. "<O>" .. numberText(v.Offset) .. "</O>")
end

local function udim2XML(name, v)
    return element("UDim2", name,
        "<XS>" .. numberText(v.XScale) .. "</XS>"
        .. "<XO>" .. numberText(v.XOffset) .. "</XO>"
        .. "<YS>" .. numberText(v.YScale) .. "</YS>"
        .. "<YO>" .. numberText(v.YOffset) .. "</YO>")
end

local function cframeXML(name, v)
    local c = v.Components
    if type(c) ~= "table" or #c ~= 12 then return nil end

    local keys = {
        "X", "Y", "Z", "R00", "R01", "R02",
        "R10", "R11", "R12", "R20", "R21", "R22"
    }
    local parts = {}
    for i, key in ipairs(keys) do
        parts[#parts + 1] = "<" .. key .. ">"
            .. numberText(c[i]) .. "</" .. key .. ">"
    end
    return element("CoordinateFrame", name, table.concat(parts))
end

local function propertyXML(name, value)
    if type(value) ~= "table" or value.__type == nil then
        return scalarXML(name, value)
    end

    local kind = value.__type
    if kind == "Vector2" then return vector2XML(name, value) end
    if kind == "Vector3" then return vector3XML(name, value) end
    if kind == "Color3" then return color3XML(name, value) end
    if kind == "UDim" then return udimXML(name, value) end
    if kind == "UDim2" then return udim2XML(name, value) end
    if kind == "CFrame" then return cframeXML(name, value) end
    return nil
end

local function xmlInstance(data, state)
    if type(data) ~= "table" or type(data.ClassName) ~= "string"
        or type(data.Properties) ~= "table" then
        error("Invalid serialized instance data")
    end

    state.Ref = state.Ref + 1
    local referent = string.format("RBX%032X", state.Ref)

    local names = {}
    for name in pairs(data.Properties) do
        names[#names + 1] = name
    end
    table.sort(names)

    local props = {}
    for _, name in ipairs(names) do
        local encoded = propertyXML(name, data.Properties[name])
        if encoded then props[#props + 1] = encoded end
    end

    if data.Properties.Name == nil then
        props[#props + 1] = element("string", "Name",
            escapeXML(data.Name or data.ClassName))
    end

    local children = {}
    for _, child in ipairs(data.Children or {}) do
        children[#children + 1] = xmlInstance(child, state)
    end

    return '<Item class="' .. escapeXML(data.ClassName)
        .. '" referent="' .. referent .. '">'
        .. '<Properties>' .. table.concat(props) .. '</Properties>'
        .. table.concat(children)
        .. '</Item>'
end

function USSI.EncodeXML(root)
    local project = USSI.Serialize(root)
    local item = xmlInstance(project.Root, { Ref = 0 })

    local xml = '<?xml version="1.0" encoding="utf-8"?>'
        .. '<roblox version="4">'
        .. '<External>null</External><External>nil</External>'
        .. item .. '</roblox>'

    return xml, project.InstanceCount
end

function USSI.ExportXML(root, filename)
    if not validFilename(filename) then
        return false, "Invalid filename; use letters, numbers, _ or -"
    end

    local folderOK, folderError = ensureFolder()
    if not folderOK then return false, folderError end

    local ok, xml, count = pcall(function()
        return USSI.EncodeXML(root)
    end)
    if not ok then return false, tostring(xml) end

    local path = USSI.Config.ExportFolder .. "/" .. filename .. ".rbxmx"
    local saved, result = writeOutput(path, xml)
    if not saved then return false, result end

    return true, {
        Path = result,
        Instances = count,
        Format = "Roblox XML model (.rbxmx)",
        Version = USSI.Version
    }
end

function USSI.GetInfo()
    return {
        Name = USSI.Name,
        Version = USSI.Version,
        Formats = { "USSI JSON", "Roblox XML model (.rbxmx)" },
        MaxDepth = USSI.Config.MaxDepth,
        MaxInstances = USSI.Config.MaxInstances
    }
end

print("[USSI] " .. USSI.Name .. " v" .. USSI.Version .. " loaded")

return USSI
