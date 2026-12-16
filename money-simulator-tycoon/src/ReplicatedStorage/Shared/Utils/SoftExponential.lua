-- Soft exponential price / income helpers (shared, pure functions).

local SoftExponential = {}

--[[
	price = basePrice * (growth ^ ownedCount)
	growth typically 1.12 – 1.25 for a soft feel.
]]
function SoftExponential.price(basePrice: number, growth: number, ownedCount: number): number
	return math.floor(basePrice * (growth ^ ownedCount) + 0.5)
end

--[[
	Cumulative cost of buying `amount` more units starting from ownedCount.
]]
function SoftExponential.bulkPrice(basePrice: number, growth: number, ownedCount: number, amount: number): number
	local total = 0
	for i = 0, amount - 1 do
		total += SoftExponential.price(basePrice, growth, ownedCount + i)
	end
	return total
end

--[[
	Soft power curve for progression tiers / income scaling.
	value = base * (1 + owned)^exponent
]]
function SoftExponential.scaled(base: number, owned: number, exponent: number): number
	return base * ((1 + owned) ^ exponent)
end

return SoftExponential
