--[[
    USSI - Universal SaveInstance
    Single File Edition
    Version: 1.0.0

    Exports authorized project models to JSON.
]]

local USSI = {}

USSI.Name = "Universal SaveInstance"
USSI.Version = "1.0.0"

local HttpService = game:GetService("HttpService")

USSI.Config = {
    MaxDepth = 100,
    MaxInstances = 10000,
    ExportFolder = "USSI"
}

--------------------------------------------------
-- VALUE SERIALIZATION
--------------------------------------------------

local function encodeValue(value)
    local kind = typeof(value)

    if kind == "string"
        or kind == "number"
        or kind == "boolean" then
        return value
    end

    if kind == "Vector2" then
        return {
            __type = kind,
            X = value.X,
            Y = value.Y
        }
    end

    if kind == "Vector3" then
        return {
            __type = kind,
            X = value.X,
            Y = value.Y,
            Z = value.Z
        }
    end

    if kind == "Color3" then
        return {
            __type = kind,
            R = value.R,
            G = value.G,
            B = value.B
        }
    end

    if kind == "UDim2" then
        return {
            __type = kind,
            XScale = value.X.Scale,
            XOffset = value.X.Offset,
            YScale = value.Y.Scale,
            YOffset = value.Y.Offset
        }
    end

    if kind == "CFrame" then
        return {
            __type = kind,
            Components = {value:GetComponents()}
        }
    end

    if kind == "UDim" then
        return {
            __type = kind,
            Scale = value.Scale,
            Offset = value.Offset
        }
    end

    if kind == "EnumItem" then
        return {
            __type = kind,
            Name = value.Name,
            EnumType = tostring(value.EnumType)
        }
    end

    return nil
end

--------------------------------------------------
-- INSTANCE SERIALIZATION
--------------------------------------------------

local Properties = {
    "Name",
    "Archivable",
    "Anchored",
    "CanCollide",
    "CanTouch",
    "CanQuery",
    "Transparency",
    "Reflectance",
    "Size",
    "Position",
    "CFrame",
    "Color",
    "Material",
    "Shape",
    "Orientation",
    "Text",
    "TextSize",
    "TextColor3",
    "BackgroundColor3",
    "Visible",
    "Enabled",
    "Value"
}

local BlockedClasses = {
    Script = true,
    LocalScript = true,
    ModuleScript = true
}

local function serializeInstance(instance, state, depth)
    if depth > USSI.Config.MaxDepth then
        error("Maximum hierarchy depth exceeded")
    end

    state.Count += 1

    if state.Count > USSI.Config.MaxInstances then
        error("Maximum instance count exceeded")
    end

    if BlockedClasses[instance.ClassName] then
        return nil
    end

    local result = {
        ClassName = instance.ClassName,
        Name = instance.Name,
        Properties = {},
        Children = {}
    }

    for _, property in ipairs(Properties) do
        local success, value = pcall(function()
            return instance[property]
        end)

        if success then
            local encoded = encodeValue(value)

            if encoded ~= nil then
                result.Properties[property] = encoded
            end
        end
    end

    for _, child in ipairs(instance:GetChildren()) do
        local childData = serializeInstance(
            child,
            state,
            depth + 1
        )

        if childData then
            table.insert(result.Children, childData)
        end
    end

    return result
end

--------------------------------------------------
-- PUBLIC SERIALIZE API
--------------------------------------------------

function USSI.Serialize(root)
    assert(
        typeof(root) == "Instance",
        "Expected an Instance"
    )

    local state = {
        Count = 0
    }

    return {
        Format = "USSI",
        Version = USSI.Version,
        InstanceCount = 0,
        Root = serializeInstance(root, state, 1)
    }
end

--------------------------------------------------
-- FILE EXPORT
--------------------------------------------------

function USSI.Export(root, filename)
    assert(
        type(writefile) == "function",
        "Filesystem write support unavailable"
    )

    assert(
        type(filename) == "string"
            and filename:match("^[%w_-]+$"),
        "Invalid filename"
    )

    local success, project = pcall(function()
        return USSI.Serialize(root)
    end)

    if not success then
        return false, tostring(project)
    end

    local jsonSuccess, json = pcall(function()
        return HttpService:JSONEncode(project)
    end)

    if not jsonSuccess then
        return false, tostring(json)
    end

    local folder = USSI.Config.ExportFolder

    if type(isfolder) == "function"
        and type(makefolder) == "function" then

        if not isfolder(folder) then
            makefolder(folder)
        end
    end

    local path = folder .. "/" .. filename .. ".json"

    local saved, err = pcall(function()
        writefile(path, json)
    end)

    if not saved then
        return false, tostring(err)
    end

    return true, {
        Path = path,
        Instances = project.InstanceCount,
        Version = USSI.Version
    }
end

--------------------------------------------------
-- INFORMATION
--------------------------------------------------

function USSI.GetInfo()
    return {
        Name = USSI.Name,
        Version = USSI.Version,
        Format = "JSON"
    }
end

print("[USSI] Single-file edition loaded")
print("[USSI] Version: " .. USSI.Version)

return USSI
