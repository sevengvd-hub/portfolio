-- Human-readable Cash formatting (shared).

local FormatNumber = {}

local SUFFIXES = {
	"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc",
}

function FormatNumber.cash(value: number): string
	if value ~= value or value == math.huge or value == -math.huge then
		return "—"
	end
	local sign = ""
	if value < 0 then
		sign = "-"
		value = -value
	end
	if value < 1000 then
		if value == math.floor(value) then
			return sign .. tostring(math.floor(value)) .. " $"
		end
		return string.format("%s%.1f $", sign, value)
	end

	local tier = math.min(math.floor(math.log10(value) / 3), #SUFFIXES - 1)
	local scaled = value / (1000 ^ tier)
	local suffix = SUFFIXES[tier + 1]
	if scaled >= 100 then
		return string.format("%s%.0f%s $", sign, scaled, suffix)
	elseif scaled >= 10 then
		return string.format("%s%.1f%s $", sign, scaled, suffix)
	else
		return string.format("%s%.2f%s $", sign, scaled, suffix)
	end
end

function FormatNumber.rate(value: number): string
	return FormatNumber.cash(value) .. "/s"
end

function FormatNumber.timer(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

return FormatNumber
