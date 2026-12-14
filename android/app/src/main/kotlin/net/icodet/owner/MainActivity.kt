package net.icodet.owner

import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity

// local_auth needs a FragmentActivity to show the biometric prompt.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Keeps the home-screen widget current while the app is closed.
        WidgetRefresh.schedule(applicationContext)
    }
}
