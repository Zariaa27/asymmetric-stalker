--!strict

export type PayoutContext = {
	Participation: boolean,
	SurvivalSeconds: number,
	Escape: boolean,
	Stun: number,
	DecoyBait: number,
	HunterEliminations: number,
	HunterSweep: boolean,
	FirstWinOfDay: boolean,
	Mvp: boolean,
	LobbyPlayerCount: number,
	EscapeStreak: number,
	VIP: boolean,
	ServerTwoX: boolean,
}

local PayoutCalculator = {}

local function lobbyMultiplier(playerCount: number): number
	if playerCount <= 6 then
		return 0.85
	elseif playerCount >= 12 then
		return 1.15
	end
	return 0.85 + ((playerCount - 6) / 6) * 0.30
end

local function escapeStreakMultiplier(streak: number): number
	if streak >= 10 then
		return 1.50
	elseif streak >= 5 then
		return 1.30
	elseif streak >= 3 then
		return 1.15
	end
	return 1
end

function PayoutCalculator.Calculate(context: PayoutContext, config: any): number
	local payout = 0
	if context.Participation then
		payout += config.ParticipationCoins
	end
	payout += math.min(config.SurvivalCap, math.floor(math.max(0, context.SurvivalSeconds) / 6))
	if context.Escape then
		payout += config.EscapeCoins
	end
	payout += math.max(0, math.floor(context.Stun)) * config.StunCoins
	payout += math.max(0, math.floor(context.DecoyBait)) * config.DecoyBaitCoins
	payout += math.max(0, math.floor(context.HunterEliminations)) * config.HunterEliminationCoins
	if context.HunterSweep then
		payout += config.HunterSweepBonusCoins
	end
	if context.FirstWinOfDay then
		payout += config.FirstWinOfDayCoins
	end
	if context.Mvp then
		payout += config.MvpBonusCoins
	end

	payout = math.floor(
		payout
			* lobbyMultiplier(context.LobbyPlayerCount)
			* escapeStreakMultiplier(context.EscapeStreak)
	)
	if context.VIP then
		payout = math.floor(payout * 1.25)
	end
	if context.ServerTwoX then
		payout *= 2
	end
	return math.max(0, payout)
end

return PayoutCalculator
