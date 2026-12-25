package net.sakurabit.japanstationmap.core.design

import androidx.annotation.StringRes
import net.sakurabit.japanstationmap.core.data.PinLayer
import net.sakurabit.japanstationmap.core.data.PlaceCategory

@get:StringRes
val PlaceCategory.title: Int
    get() =
        when (this) {
            PlaceCategory.Temple -> R.string.design_category_temple
            PlaceCategory.Shrine -> R.string.design_category_shrine
            PlaceCategory.Castle -> R.string.design_category_castle
            PlaceCategory.Garden -> R.string.design_category_garden
            PlaceCategory.View -> R.string.design_category_view
            PlaceCategory.Food -> R.string.design_category_food
            PlaceCategory.Museum -> R.string.design_category_museum
            else -> outingTitle
        }

@get:StringRes
private val PlaceCategory.outingTitle: Int
    get() =
        when (this) {
            PlaceCategory.Park -> R.string.design_category_park
            PlaceCategory.Nature -> R.string.design_category_nature
            PlaceCategory.Onsen -> R.string.design_category_onsen
            PlaceCategory.Leisure -> R.string.design_category_leisure
            PlaceCategory.Roadside -> R.string.design_category_roadside
            else -> R.string.design_category_historic
        }

val PlaceCategory.icon: JRIcons
    get() =
        when (this) {
            PlaceCategory.Temple -> JRIcons.Temple
            PlaceCategory.Shrine -> JRIcons.ToriiAlt
            PlaceCategory.Castle, PlaceCategory.Garden -> JRIcons.Pagoda
            PlaceCategory.View -> JRIcons.Tower
            PlaceCategory.Food -> JRIcons.Ramen
            PlaceCategory.Museum -> JRIcons.Museum
            else -> outingIcon
        }

private val PlaceCategory.outingIcon: JRIcons
    get() =
        when (this) {
            PlaceCategory.Onsen -> JRIcons.Onsen
            PlaceCategory.Leisure -> JRIcons.FerrisWheel
            PlaceCategory.Roadside -> JRIcons.Signpost
            PlaceCategory.Historic -> JRIcons.Pagoda
            else -> JRIcons.Tree
        }

val PlaceCategory.tint: JRColor
    get() =
        when (this) {
            PlaceCategory.Temple, PlaceCategory.Shrine, PlaceCategory.Castle, PlaceCategory.Garden,
            PlaceCategory.Historic,
            -> JRColor.History

            PlaceCategory.Food, PlaceCategory.Roadside -> JRColor.CategoryFood

            PlaceCategory.Museum -> JRColor.CategoryMuseum

            else -> JRColor.Sights
        }

val PinLayer.tint: JRColor
    get() =
        when (this) {
            PinLayer.History -> JRColor.History
            PinLayer.Sights -> JRColor.Sights
        }

val PinLayer.onTint: JRColor
    get() =
        when (this) {
            PinLayer.History -> JRColor.OnColored
            PinLayer.Sights -> JRColor.OnSights
        }
