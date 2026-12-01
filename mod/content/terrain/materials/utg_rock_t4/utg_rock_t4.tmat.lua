function data()
return {
	name = _("Alpine rock test 4 (Rock037, ambientCG CC0)"),

	icon = "utg_rock_t4.tga",
	previewIcon = "utg_rock_t4.tga",
	detailColorTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_t4/tex/utg_rock_t4_alb.dds",
	detailMetalGlossAoHTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_t4/tex/utg_rock_t4_mgah.dds",
	detailNormalTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_t4/tex/utg_rock_t4_nrm.dds",
	overlayTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_light/tex/utg_rock_overlay.dds",
	desc = _("Paint the ground with the materials brush."),

	detailSize = 1 / 128,
	overlaySize = 0.000667,
	overlayStrength = 0.25,

	categories = {"rock"},
	order = 170,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
