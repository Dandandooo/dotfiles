-- CPU + GPU power draw in watts (ported from the old quickshell Power.qml).
-- CPU: RAPL package energy counter, readable thanks to the udev rule in
-- nixos/configuration.nix. GPU: amdgpu hwmon power1_average.

local RAPL = "/sys/class/powercap/intel-rapl:0"
local GPU = "/sys/bus/pci/devices/0000:09:00.0"

local function readNumber(path)
	local s = noctalia.readFile(path)
	if not s then
		return nil
	end
	return tonumber((string.gsub(s, "%s+", "")))
end

-- hwmonN changes between boots; resolve it once at load.
local function findGpuPower()
	local entries = noctalia.listDir(GPU .. "/hwmon")
	if not entries then
		return nil
	end
	for _, name in ipairs(entries) do
		local path = GPU .. "/hwmon/" .. name .. "/power1_average"
		if noctalia.fileExists(path) then
			return path
		end
	end
	return nil
end

local maxEnergy = readNumber(RAPL .. "/max_energy_range_uj")
local gpuPowerPath = findGpuPower()

local prevEnergy, prevTime
local cpuWatts, gpuWatts = 0, 0

noctalia.setUpdateInterval(1000)
barWidget.setGlyph("bolt")

function update()
	local energy = readNumber(RAPL .. "/energy_uj")
	local now = os.clock() -- Luau: monotonic, high resolution
	if energy and prevEnergy and now > prevTime then
		local delta = energy - prevEnergy
		if delta < 0 and maxEnergy then
			delta += maxEnergy -- counter wrapped
		end
		cpuWatts = delta / ((now - prevTime) * 1e6) -- uJ / us = W
	end
	prevEnergy, prevTime = energy, now

	if gpuPowerPath then
		gpuWatts = (readNumber(gpuPowerPath) or 0) / 1e6 -- uW -> W
	end

	barWidget.setText(string.format("%.1fW", cpuWatts + gpuWatts))
	barWidget.setTooltip({
		{ "CPU", string.format("%.1f W", cpuWatts) },
		{ "GPU", string.format("%.1f W", gpuWatts) },
	})
end
