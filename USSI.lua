--[[
    USSI - Universal SaveInstance
    Version: 1.0.0
    Language: Luau

    Initial serialization engine.
]]

local USSI = {}

USSI.Version = "1.0.0"

USSI.Config = {
    Folder = "USSI",
    ProjectsFolder = "USSI/Projects",
    IncludeChildren = true,
    IncludeProperties = true,
    PrettyJSON = true
}

local HttpService = game:GetService("HttpService")

--------------------------------------------------
-- FILE SYSTEM
--------------------------------------------------

local function createFolders()
    if type(isfolder) ~= "function" then
        return false, "Filesystem unavailable"
    end

    for _, folder in ipairs({
        "USSI",
        "USSI/Projects"
    }) do
        if not isfolder(folder) then
            makefolder(folder)
        end
    end

    return true
end

--------------------------------------------------
-- VALUE SERIALIZER
--------------------------------------------------

local function serializeValue(value)
    local kind = typeof(value)

    if kind == "nil" or kind == "string"
        or kind == "number" or kind == "boolean" then
        return value
    end

    if kind == "Vector2" then
        return {
            __type = "Vector2",
            X = value.X,
            Y = value.Y
        }
    end

    if kind == "Vector3" then
        return {
            __type = "Vector3",
            X = value.X,
            Y = value.Y,
            Z = value.Z
        }
    end

    if kind == "Color3" then
        return {
            __type = "Color3",
            R = value.R,
            G = value.G,
            B = value.B
        }
    end

    if kind == "UDim2" then
        return {
            __type = "UDim2",
            XScale = value.X.Scale,
            XOffset = value.X.Offset,
            YScale = value.Y.Scale,
            YOffset = value.Y.Offset
        }
    end

    if kind == "CFrame" then
        return {
            __type = "CFrame",
            Components = {value:GetComponents()}
        }
    end

    if kind == "UDim" then
        return {
            __type = "UDim",
            Scale = value.Scale,
            Offset = value.Offset
        }
    end

    if kind == "EnumItem" then
        return {
            __type = "EnumItem",
            EnumType = tostring(value.EnumType),
            Name = value.Name
        }
    end

    return nil
end

--------------------------------------------------
-- INSTANCE SERIALIZER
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
    "Value",
    "MaxHealth",
    "Health"
}

local function serializeInstance(instance)
    local output = {
        Name = instance.Name,
        ClassName = instance.ClassName,
        Properties = {},
        Children = {}
    }

    if USSI.Config.IncludeProperties then
        for _, property in ipairs(Properties) do
            local success, value = pcall(function()
                return instance[property]
            end)

            if success then
                local serialized = serializeValue(value)

                if serialized ~= nil then
                    output.Properties[property] = serialized
                end
            end
        end
    end

    if USSI.Config.IncludeChildren then
        for _, child in ipairs(instance:GetChildren()) do
            local success, childData = pcall(
                serializeInstance,
                child
            )

            if success and childData then
                table.insert(output.Children, childData)
            end
        end
    end

    return output
end

--------------------------------------------------
-- PUBLIC SERIALIZER
--------------------------------------------------

function USSI.Serialize(root)
    assert(
        typeof(root) == "Instance",
        "USSI: Expected an Instance"
    )

    return {
        Format = "USSI",
        Version = USSI.Version,
        Root = serializeInstance(root)
    }
end

--------------------------------------------------
-- JSON EXPORT
--------------------------------------------------

function USSI.ExportJSON(root, filename)
    if type(writefile) ~= "function" then
        return false, "writefile unavailable"
    end

    local success, data = pcall(function()
        return HttpService:JSONEncode(
            USSI.Serialize(root)
        )
    end)

    if not success then
        return false, data
    end

    local folderSuccess, folderError = pcall(createFolders)

    if not folderSuccess then
        return false, folderError
    end

    local path = USSI.Config.ProjectsFolder
        .. "/" .. filename .. ".json"

    local saved, err = pcall(function()
        writefile(path, data)
    end)

    return saved, saved and path or err
end

--------------------------------------------------
-- PUBLIC API
--------------------------------------------------

function USSI.GetVersion()
    return USSI.Version
end

function USSI.GetConfig()
    return USSI.Config
end

function USSI.SetConfig(key, value)
    assert(
        USSI.Config[key] ~= nil,
        "Unknown configuration option"
    )

    USSI.Config[key] = value
end

--------------------------------------------------
-- INITIALIZATION
--------------------------------------------------

print("[USSI] Universal SaveInstance loaded")
print("[USSI] Version: " .. USSI.Version)

return USSI
