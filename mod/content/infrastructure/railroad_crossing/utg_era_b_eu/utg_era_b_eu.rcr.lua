-- Copy of the game's European level crossing for UTG's own climate "Temperate (Alpine rock)": crossings are
-- listed per climate, and without one building a road across a railway crashed the game (2026-12-01).
function data()
return {
	description = {
		name = _("INFRA_RCR_ERA_B_NAME"),
		icon = "utg_era_b_eu.tga",
		description = _("INFRA_RCR_ERA_B_NAME")
	},
	soundFileName = "::/infrastructure/railroad_crossing/shared/railroad_crossing.wav",
	config = {
		{ modelLeft = "::/infrastructure/railroad_crossing/shared/eu_a_simple.mdl", modelRight = "::/infrastructure/railroad_crossing/era_b_eu/eu_b_barrier_small.mdl", streetWidth = 12.0 },
		{ modelLeft = "::/infrastructure/railroad_crossing/shared/eu_a_simple.mdl", modelRight = "::/infrastructure/railroad_crossing/era_b_eu/eu_b_barrier_small.mdl", streetWidth = 18.0 },
		{ modelLeft = "::/infrastructure/railroad_crossing/shared/eu_a_simple.mdl", modelRight = "::/infrastructure/railroad_crossing/era_b_eu/eu_b_barrier_medium.mdl", streetWidth = 22.0 },
		{ modelLeft = "::/infrastructure/railroad_crossing/shared/eu_a_simple.mdl", modelRight = "::/infrastructure/railroad_crossing/era_b_eu/eu_b_barrier_large.mdl", streetWidth = 28.0 },
	},
	speedLimit = 160.0 / 3.6,
	availability = {
		yearFrom = 1925,
		yearTo = 1975,
	},
	menuCategory = {
		categories = {
			{
				order = 40,
			},
		},
	},
	cost = 16000,
	trafficDelay = 2500,
	categoryList = {
		categories = {
			"utg_alpine.clima",
		},
	},
}
end
