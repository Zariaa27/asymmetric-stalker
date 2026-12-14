--!strict

local Validators = require(script.Parent.Validators)

export type Direction = "ClientToServer" | "ServerToClient"

export type RemoteDefinition = {
	Direction: Direction,
	RateLimit: { Rate: number, Burst: number }?,
	RequiresNonce: boolean?,
	Validate: ((payload: any) -> boolean)?,
}

local SETTINGS_SPEC: { [string]: (any) -> boolean } = {
	MusicVolume = function(value: any): boolean
		return Validators.IsNumberInRange(value, 0, 1)
	end,
	SfxVolume = function(value: any): boolean
		return Validators.IsNumberInRange(value, 0, 1)
	end,
	ReducedGore = Validators.IsBoolean,
	CameraShake = function(value: any): boolean
		return Validators.IsNumberInRange(value, 0, 1)
	end,
	ColorblindMode = function(value: any): boolean
		return Validators.IsEnum(value, {
			None = true,
			Deuteranopia = true,
			Protanopia = true,
			Tritanopia = true,
		})
	end,
	MobileButtonScale = function(value: any): boolean
		return Validators.IsNumberInRange(value, 0.5, 2)
	end,
	SprintMode = function(value: any): boolean
		return Validators.IsEnum(value, { Hold = true, Toggle = true })
	end,
	ShowFps = Validators.IsBoolean,
}

local Definitions: { [string]: RemoteDefinition } = {
	-- Server -> client
	["Round/State"] = { Direction = "ServerToClient" },
	["Round/ModeState"] = { Direction = "ServerToClient" },
	["Round/VoteUpdate"] = { Direction = "ServerToClient" },
	["Round/Results"] = { Direction = "ServerToClient" },
	["Role/Assigned"] = { Direction = "ServerToClient" },
	["Hunt/Proximity"] = { Direction = "ServerToClient" },
	["Hunt/Noise"] = { Direction = "ServerToClient" },
	["Combat/Hit"] = { Direction = "ServerToClient" },
	["Gadget/State"] = { Direction = "ServerToClient" },
	["Gadget/Placed"] = { Direction = "ServerToClient" },
	["Morph/Result"] = { Direction = "ServerToClient" },
	["Profile/Sync"] = { Direction = "ServerToClient" },
	["Economy/Payout"] = { Direction = "ServerToClient" },
	["Leaderboard/Update"] = { Direction = "ServerToClient" },
	["BattlePass/State"] = { Direction = "ServerToClient" },
	["Shop/Result"] = { Direction = "ServerToClient" },
	["Notify"] = { Direction = "ServerToClient" },
	["Hide/State"] = { Direction = "ServerToClient" },
	["AntiCheat/Correction"] = { Direction = "ServerToClient" },

	-- Client -> server (intents only)
	["Hide/Leave"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 2, Burst = 3 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {})
		end,
	},
	["Round/ChooseMode"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 2, Burst = 4 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				mode = function(value: any): boolean
					return value == "Solo" or value == "Multiplayer"
				end,
			})
		end,
	},
	["Round/Vote"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 2, Burst = 4 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				mapId = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
			})
		end,
	},
	["Round/VolunteerHunter"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, { enabled = Validators.IsBoolean })
		end,
	},
	["Combat/Attack"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 3, Burst = 5 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {})
		end,
	},
	["Gadget/Use"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 2, Burst = 4 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				gadgetId = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
				x = Validators.IsFiniteNumber,
				y = Validators.IsFiniteNumber,
				z = Validators.IsFiniteNumber,
			})
		end,
	},
	["Morph/Request"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, { prop = Validators.IsPresent })
		end,
	},
	["Morph/Exit"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {})
		end,
	},
	["Emote/Play"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				emoteId = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
			})
		end,
	},
	["Shop/Buy"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 2, Burst = 4 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				itemId = function(value: any): boolean
					return Validators.IsString(value, 64)
				end,
				qty = function(value: any): boolean
					return Validators.IsIntegerInRange(value, 1, 10)
				end,
			})
		end,
	},
	["Crate/Open"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 3 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				crateId = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
				qty = function(value: any): boolean
					return Validators.IsIntegerInRange(value, 1, 10)
				end,
			})
		end,
	},
	["Quest/Claim"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 2, Burst = 4 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				questId = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
			})
		end,
	},
	["Quest/Reroll"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				questId = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
			})
		end,
	},
	["Settings/Update"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 2, Burst = 4 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsPartialTable(payload, SETTINGS_SPEC)
		end,
	},
	["Onboarding/Complete"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {})
		end,
	},
	["Report/Submit"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				targetUserId = function(value: any): boolean
					return Validators.IsIntegerInRange(value, 1, 2_147_483_647)
				end,
				reason = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
			})
		end,
	},
	["Leaderboard/Request"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {})
		end,
	},
	["Radio/Set"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				stationId = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
			})
		end,
	},
	["Class/SelectHider"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				classId = function(value: any): boolean
					return value == "Mimic" or value == "Sprinter" or value == "Tinkerer"
				end,
			})
		end,
	},
	["Class/SelectStalker"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				classId = function(value: any): boolean
					return value == "Warden" or value == "Stalker" or value == "Puppeteer"
				end,
			})
		end,
	},
	["Ability/Use"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 2, Burst = 4 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				abilityId = function(value: any): boolean
					return value == "SprintBurst"
						or value == "MimicMorph"
						or value == "InstantDecoy"
						or value == "WardenSweep"
						or value == "WardenSnare"
						or value == "Bloodscent"
						or value == "StalkerLunge"
						or value == "PuppeteerHound"
						or value == "PuppeteerEcho"
				end,
			})
		end,
	},
	["Lobby/CreatePrivate"] = {
		Direction = "ClientToServer",
		RateLimit = { Rate = 1, Burst = 2 },
		RequiresNonce = true,
		Validate = function(payload: any): boolean
			return Validators.IsTableShape(payload, {
				duration = function(value: any): boolean
					return value == "Fast" or value == "Standard" or value == "Long"
				end,
				hunterMode = function(value: any): boolean
					return value == "One" or value == "Two"
				end,
				mapId = function(value: any): boolean
					return Validators.IsString(value, 32)
				end,
			})
		end,
	},
}

return Definitions
