package net.sakurabit.japanstationmap

import android.graphics.Color
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import net.sakurabit.japanstationmap.core.design.ComponentCatalog
import net.sakurabit.japanstationmap.core.location.LocationPermission

class MainActivity : ComponentActivity() {
    private val app: AppViewModel by viewModels {
        viewModelFactory { initializer { AppViewModel(application, LaunchOptions.of(application, intent)) } }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val options = LaunchOptions.of(this, intent)
        val clear = SystemBarStyle.auto(Color.TRANSPARENT, Color.TRANSPARENT)
        enableEdgeToEdge(statusBarStyle = clear, navigationBarStyle = clear)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) window.isNavigationBarContrastEnforced = false
        setContent {
            if (options.showsPlaybook) {
                ComponentCatalog()
            } else {
                LocationPermission(app.locationSource)
                RootScreen(app.model)
            }
        }
    }
}
