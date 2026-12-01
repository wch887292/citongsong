package com.citonsong.app

import android.app.Application
import com.citonsong.app.data.DemoRepository
import com.citonsong.app.data.UserPrefs

class AppContainer(app: Application) {
    val demoRepository = DemoRepository(app)
    val userPrefs = UserPrefs(app)
}

class CitonSongApp : Application() {

    lateinit var container: AppContainer
        private set

    override fun onCreate() {
        super.onCreate()
        container = AppContainer(this)
    }
}