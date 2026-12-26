local failures = 0
local registrations = {}
local classInfo

local function check(isTrue, behaviour)
  if isTrue then io.write("  ok:   " .. behaviour .. "\n") return end
  failures = failures + 1
  io.write("  FAIL: " .. behaviour .. "\n")
end

Global.call = function(name, parameters)
  if name == "api_class_getClass" then return classInfo end
  if name == "api_class_registerClass" then
    classInfo = parameters[2]
    table.insert(registrations, parameters[1])
  end
end

resetCapture()
PENDING_CONDITIONS, _G.WAIT_RUN, _G.ALL_OBJECTS = {}, true, {}
load(TRAP_SOURCE)()
check(#registrations == 0, "nothing is registered while the class is missing")

classInfo = {}
runReadyConditions()
check(#registrations == 1 and #classInfo.spawn == 1, "the menu entry is added once the class exists")

load(TRAP_SOURCE)()
check(#classInfo.spawn == 1, "reloading the script does not duplicate the menu entry")

io.write(failures == 0 and "ALL PASS\n" or failures .. " FAILURE(S)\n")
return failures
