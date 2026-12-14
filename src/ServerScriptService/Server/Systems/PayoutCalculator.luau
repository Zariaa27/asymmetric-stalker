--!strict

export type PayoutContext = {
	Participation: boolean,
	Escape: boolean,
	HunterEliminations: number,
	HunterSweep: boolean,
	Mvp: boolean,
}

local PayoutCalculator = {}

function PayoutCalculator.Calculate(context: PayoutContext, config: any): number
	local payout = 0
	if context.Participation then
		payout += config.ParticipationCoins
	end
	if context.Escape then
		payout += config.EscapeCoins
	end
	payout += math.max(0, context.HunterEliminations) * config.HunterEliminationCoins
	if context.HunterSweep then
		payout += config.HunterSweepBonusCoins
	end
	if context.Mvp then
		payout += config.MvpBonusCoins
	end
	return payout
end

return PayoutCalculator
