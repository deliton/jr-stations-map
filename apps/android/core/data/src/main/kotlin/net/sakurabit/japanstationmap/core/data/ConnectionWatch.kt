package net.sakurabit.japanstationmap.core.data

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network

class ConnectionWatch(private val retry: PhotoRetry) {
    private var callback: ConnectivityManager.NetworkCallback? = null

    fun start(context: Context) {
        if (callback != null) return
        val connections = context.getSystemService(ConnectivityManager::class.java) ?: return
        val listener = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = retry.connectionChanged(isOnline = true)

            override fun onLost(network: Network) = retry.connectionChanged(isOnline = false)
        }
        callback = listener
        if (connections.activeNetwork == null) retry.connectionChanged(isOnline = false)
        connections.registerDefaultNetworkCallback(listener)
    }
}
