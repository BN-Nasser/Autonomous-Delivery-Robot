package com.example.deliverybot

import android.os.Bundle
import android.util.Log
import android.view.View
import android.widget.*
import androidx.appcompat.app.AppCompatActivity
import com.example.deliverybot.net.RosBridgeClient

class AddressActivity : AppCompatActivity() {
    private val TAG = "DeliveryBot/Address"
    private lateinit var tvStatus: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_address)

        val rg = findViewById<RadioGroup>(R.id.rgLocations)
        val etOther = findViewById<EditText>(R.id.etOther)
        val btnConfirm = findViewById<Button>(R.id.btnConfirmAddress)
        tvStatus = findViewById(R.id.tvStatus)

        rg.setOnCheckedChangeListener { _, checkedId ->
            etOther.visibility = if (checkedId == R.id.rbOther) View.VISIBLE else View.GONE
        }

        // Subscribe to robot feedback (optional)
        try {
            RosBridgeClient.subscribe("/app/goal_status") { msg ->
                runOnUiThread { tvStatus.text = "Robot: $msg" }
            }
        } catch (t: Throwable) {
            Log.e(TAG, "subscribe failed", t)
        }

        btnConfirm.setOnClickListener {
            val selectedText = when (rg.checkedRadioButtonId) {
                R.id.rbLibrary -> "Library"
                R.id.rbLab -> "Lab"
                R.id.rbLobby -> "Lobby"
                R.id.rbCafeteria -> "Cafeteria"
                R.id.rbOther -> etOther.text.toString().ifBlank { "Other" }
                else -> ""
            }

            if (selectedText.isBlank()) {
                Toast.makeText(this, "Please select a valid location", Toast.LENGTH_SHORT).show()
                return@setOnClickListener
            }

            if (!RosBridgeClient.isConnected()) {
                Toast.makeText(this, "Not connected to robot. Press Save / Connect first.", Toast.LENGTH_SHORT).show()
                return@setOnClickListener
            }

            try {
                RosBridgeClient.publish("/app/goal_name", selectedText)
                tvStatus.text = "Sent: $selectedText"
                Toast.makeText(this, "Sent to robot: $selectedText", Toast.LENGTH_SHORT).show()
            } catch (t: Throwable) {
                Log.e(TAG, "publish failed", t)
                Toast.makeText(this, "Failed to send goal", Toast.LENGTH_SHORT).show()
            }
        }
    }
}
