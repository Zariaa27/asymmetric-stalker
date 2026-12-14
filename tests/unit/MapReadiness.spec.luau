--!strict

return function(h: any)
	local MapCatalog = require("../../src/ServerStorage/Maps/MapCatalog")
	local MapReadiness = require("../../src/ServerScriptService/Server/Systems/MapReadiness")

	h:Test("all catalog maps have valid mobile-safe atmospheric profiles", function()
		local mapCount = 0
		for _, definition in MapCatalog do
			mapCount += 1
			local result = MapReadiness.ValidateLighting(definition.Lighting)
			assert(result.Valid, `{definition.Id}: {table.concat(result.Errors, "; ")}`)
			assert(
				definition.Lighting.DepthOfField.NearIntensity <= 0.2
					and definition.Lighting.DepthOfField.FarIntensity <= 0.2,
				`{definition.Id} depth-of-field is not mobile-safe`
			)
		end
		assert(mapCount == 12, "audit must cover the full 12-map catalog")
	end)

	h:Test("lighting audit rejects invalid atmosphere and post-processing values", function()
		local profile = table.clone(MapCatalog.BlackwoodManor.Lighting)
		profile.Haze = 100
		local hazeResult = MapReadiness.ValidateLighting(profile)
		assert(not hazeResult.Valid, "out-of-range haze must fail audit")

		profile = table.clone(MapCatalog.BlackwoodManor.Lighting)
		profile.DepthOfField = table.clone(profile.DepthOfField)
		profile.DepthOfField.FarIntensity = 0.8
		local dofResult = MapReadiness.ValidateLighting(profile)
		assert(not dofResult.Valid, "strong depth-of-field must fail mobile audit")
	end)

	h:Test("collision whitelist only accepts explicit non-blocking categories", function()
		assert(
			MapReadiness.IsApprovedNonCollisionReason("Foliage"),
			"foliage may be non-collidable"
		)
		assert(
			MapReadiness.IsApprovedNonCollisionReason("Particle"),
			"particle hosts may be non-collidable"
		)
		assert(
			MapReadiness.IsApprovedNonCollisionReason("Decal"),
			"surface decoration may be non-collidable"
		)
		assert(
			MapReadiness.IsApprovedNonCollisionReason("MorphTrigger"),
			"morph-through triggers may be non-collidable"
		)
		assert(
			not MapReadiness.IsApprovedNonCollisionReason("Furniture"),
			"solid props need collision"
		)
		assert(not MapReadiness.IsApprovedNonCollisionReason(nil), "missing reason must fail")
	end)
end
