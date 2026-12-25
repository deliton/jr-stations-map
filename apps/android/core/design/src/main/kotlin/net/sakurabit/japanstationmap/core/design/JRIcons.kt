package net.sakurabit.japanstationmap.core.design

import androidx.annotation.DrawableRes

enum class JRIcons(
    val token: String,
    @param:DrawableRes val resource: Int,
) {
    ArrowRight("arrow-right", R.drawable.design_icon_arrow_right),
    Atrium("atrium", R.drawable.design_icon_atrium),
    Back("back", R.drawable.design_icon_back),
    ChevronRight("chevron-right", R.drawable.design_icon_chevron_right),
    ClockHistory("clock-history", R.drawable.design_icon_clock_history),
    ClockRecent("clock-recent", R.drawable.design_icon_clock_recent),
    Close("close", R.drawable.design_icon_close),
    Eye("eye", R.drawable.design_icon_eye),
    FerrisWheel("ferris-wheel", R.drawable.design_icon_ferris_wheel),
    Ferry("ferry", R.drawable.design_icon_ferry),
    Food("food", R.drawable.design_icon_food),
    Grid("grid", R.drawable.design_icon_grid),
    Line("line", R.drawable.design_icon_line),
    Map("map", R.drawable.design_icon_map),
    Moon("moon", R.drawable.design_icon_moon),
    Museum("museum", R.drawable.design_icon_museum),
    Navigate("navigate", R.drawable.design_icon_navigate),
    Onsen("onsen", R.drawable.design_icon_onsen),
    Pagoda("pagoda", R.drawable.design_icon_pagoda),
    PinAlt("pin-alt", R.drawable.design_icon_pin_alt),
    Pin("pin", R.drawable.design_icon_pin),
    Platforms("platforms", R.drawable.design_icon_platforms),
    Ramen("ramen", R.drawable.design_icon_ramen),
    Search("search", R.drawable.design_icon_search),
    Signpost("signpost", R.drawable.design_icon_signpost),
    Staircase("staircase", R.drawable.design_icon_staircase),
    Star("star", R.drawable.design_icon_star),
    Temple("temple", R.drawable.design_icon_temple),
    ToriiAlt("torii-alt", R.drawable.design_icon_torii_alt),
    Torii("torii", R.drawable.design_icon_torii),
    Tower("tower", R.drawable.design_icon_tower),
    TrainFront("train-front", R.drawable.design_icon_train_front),
    Train("train", R.drawable.design_icon_train),
    Tree("tree", R.drawable.design_icon_tree),
    Walker("walker", R.drawable.design_icon_walker)
}
