function data()
return {
	name = _("Alpine rock (Rock031, ambientCG CC0)"),

	icon = "utg_rock_base.tga",
	previewIcon = "utg_rock_base.tga",
	detailColorTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_base/tex/utg_rock_base_alb.dds",
	detailMetalGlossAoHTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_base/tex/utg_rock_base_mgah.dds",
	detailNormalTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_base/tex/utg_rock_base_nrm.dds",
	overlayTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_overlay/utg_rock_overlay.dds",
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
