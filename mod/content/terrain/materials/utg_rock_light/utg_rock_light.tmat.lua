function data()
return {
	name = _("Alpine Rock Light"),
	icon = "utg_rock_light.tga",
	detailColorTexture = "/terrain/materials/utg_rock_light/tex/utg_rock_light_alb.dds",
	detailMetalGlossAoHTexture = "/terrain/materials/utg_rock_light/tex/utg_rock_mgah.dds",
	detailNormalTexture = "/terrain/materials/utg_rock_light/tex/utg_rock_nrm.dds",
	overlayTexture = "/terrain/materials/utg_rock_light/tex/utg_rock_overlay.dds",
	desc = _("Paint the ground with the materials brush."),
	detailSize = 1 / 45,
	overlaySize = 0.002,
	overlayStrength = 0.45,
	categories = {"rock"},
	order = 156,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
