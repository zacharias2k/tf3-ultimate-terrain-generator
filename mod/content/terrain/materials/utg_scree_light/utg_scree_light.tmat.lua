function data()
return {
	name = _("Alpine scree (light)"),

	icon = "utg_scree_light.tga",
	previewIcon = "utg_scree_light.tga",
	detailColorTexture = "ultimate_terrain_generator::/terrain/materials/utg_scree_light/tex/utg_scree_light_alb.dds",
	detailMetalGlossAoHTexture = "ultimate_terrain_generator::/terrain/materials/utg_scree_light/tex/utg_scree_mgah.dds",
	detailNormalTexture = "ultimate_terrain_generator::/terrain/materials/utg_scree_light/tex/utg_scree_nrm.dds",
	overlayTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_light/tex/utg_rock_overlay.dds",
	desc = _("Paint the ground with the materials brush."),

	detailSize = 1 / 32,
	overlaySize = 0.000667,
	overlayStrength = 0.25,

	categories = {"rock"},
	order = 162,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
