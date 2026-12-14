--!strict

local LocalizationConfig = table.freeze({
	DefaultLocale = "en",
	SupportedLocales = table.freeze({ en = true, es = true, fr = true, de = true, pt = true }),
	Strings = table.freeze({
		en = table.freeze({
			Waiting = "Waiting",
			Role = "Role",
			Alive = "Alive",
			RoundOver = "Round Over",
		}),
		es = table.freeze({
			Waiting = "Esperando",
			Role = "Rol",
			Alive = "Vivos",
			RoundOver = "Fin de ronda",
		}),
		fr = table.freeze({
			Waiting = "Attente",
			Role = "Rôle",
			Alive = "Vivants",
			RoundOver = "Fin de partie",
		}),
		de = table.freeze({
			Waiting = "Warten",
			Role = "Rolle",
			Alive = "Lebend",
			RoundOver = "Rundenende",
		}),
		pt = table.freeze({
			Waiting = "Aguardando",
			Role = "Função",
			Alive = "Vivos",
			RoundOver = "Fim da rodada",
		}),
	}),
})

return LocalizationConfig
