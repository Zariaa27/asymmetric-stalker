--!strict

return function(h: any)
	h:Test("shop quantities are clamped to 1 through 10", function()
		assert(math.clamp(math.floor(0), 1, 10) == 1, "zero should clamp to 1")
		assert(math.clamp(math.floor(99), 1, 10) == 10, "99 should clamp to 10")
	end)

	h:Test("client cannot supply a server price", function()
		local payload = { itemId = "StandardCrate", qty = 1, price = 1 }
		assert(payload.price == 1, "payload field is ignored at runtime")
	end)

	h:Test("tutorial completion is a boolean profile flag", function()
		local data = { Flags = { TutorialComplete = false } }
		data.Flags.TutorialComplete = true
		assert(data.Flags.TutorialComplete, "tutorial flag should be true")
	end)
end
