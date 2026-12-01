function data()
return {
	name = _("Alpine Rock Light (scale 2)"),
	icon = "utg_rock_light_b.tga",
	detailColorTexture = "/terrain/materials/utg_rock_light/tex/utg_rock_light_alb.dds",
	detailMetalGlossAoHTexture = "::/terrain/materials/clf_rck_01/tex/clf_rck_01_mgah.dds",
	detailNormalTexture = "::/terrain/materials/clf_rck_01/tex/clf_rck_01_nrm.dds",
	overlayTexture = "::/terrain/materials/shared/tex/overlay_0.dds",
	desc = _("Paint the ground with the materials brush."),
	detailSize = 1 / 59,
	overlaySize = 0.002,
	overlayStrength = 0.45,
	categories = {"rock"},
	order = 156,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
