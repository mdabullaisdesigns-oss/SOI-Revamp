package co.spiritofislam.soiapp

import com.ryanheise.audioservice.AudioServiceActivity

// AudioServiceActivity is FlutterActivity with the background audio engine attached,
// so the same player keeps playing when you leave the app or lock the phone.
class MainActivity : AudioServiceActivity()
