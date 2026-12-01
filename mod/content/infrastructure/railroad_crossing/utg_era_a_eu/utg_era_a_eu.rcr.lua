-- Copy of the game's European level crossing for UTG's own climate "Temperate (Alpine rock)": crossings are
-- listed per climate, and without one building a road across a railway crashed the game (2026-12-01).
function data()
return {
	description = {
		name = _("INFRA_RCR_ERA_A_NAME"),
		icon = "utg_era_a_eu.tga",
		description = _("INFRA_RCR_ERA_A_NAME")
	},
	soundFileName = "::/infrastructure/railroad_crossing/shared/railroad_crossing.wav",
	config = {
		--{ model = "railroad/signal_crossing_old.mdl", streetWidth = 0.0 }
		--{ modelLeft = "railroad/signal_crossing_old.mdl", modelRight = "railroad/signal_crossing_old.mdl" }
		{ modelRight = "::/infrastructure/railroad_crossing/shared/eu_a_simple.mdl" }
	},
	speedLimit = 120.0 / 3.6,
	availability = {
		yearFrom = 1850,
		yearTo = 1925,
	},
	menuCategory = {
		categories = {
			{
				order = 10,
			},
		},
	},
	cost = 4000,
	trafficDelay = 2500,
	categoryList = {
		categories = {
			"utg_alpine.clima",
		},
	},
}
end
