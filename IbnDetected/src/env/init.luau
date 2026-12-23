local core_environment = {}
local script_env = getfenv(0)
local global = {}

function global.getgenv()
	return core_environment
end

function global.identifyexecutor()
	return "IbnDetected", "v3"
end

core_environment._G = core_environment
rawset(script_env, "_G", core_environment)

for name, fn in global do
	core_environment[name] = fn
	rawset(script_env, name, fn)
end