package com.example.deliverybot
import com.example.deliverybot.OrdersActivity
import com.example.deliverybot.ChatActivity
import android.view.View
import com.example.deliverybot.CameraActivity

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.widget.Button
import android.widget.EditText
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity

object Prefs {
    fun saveIp(ctx: Context, ip: String) {
        ctx.getSharedPreferences("app", Context.MODE_PRIVATE).edit()
            .putString("ip", ip).apply()
    }
    fun getIp(ctx: Context): String =
        ctx.getSharedPreferences("app", Context.MODE_PRIVATE)
            .getString("ip", "10.42.0.1") ?: "10.42.0.1"
}

class MainActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        /* WIRE_CHAT_ORDERS */
        try {
            val chatIds = intArrayOf(
                resources.getIdentifier("btnOpenChat", "id", packageName),
                resources.getIdentifier("openChatButton", "id", packageName),
                resources.getIdentifier("btnChat", "id", packageName)
            ).filter { it != 0 }
            for (id in chatIds) {
                (findViewById<View>(id) as? Button)?.setOnClickListener {
                    startActivity(Intent(this, ChatActivity::class.java))
                }
            }
            val orderIds = intArrayOf(
                resources.getIdentifier("btnOrders", "id", packageName),
                resources.getIdentifier("openOrdersButton", "id", packageName),
                resources.getIdentifier("btnOpenOrders", "id", packageName)
            ).filter { it != 0 }
            for (id in orderIds) {
                (findViewById<View>(id) as? Button)?.setOnClickListener {
                    startActivity(Intent(this, OrdersActivity::class.java))
                }
            }
        } catch (_: Throwable) {}
        /* /WIRE_CHAT_ORDERS */

        val ipEdit = findViewById<EditText>(R.id.ipEdit)
        ipEdit.setText(Prefs.getIp(this))

        findViewById<Button>(R.id.btnSave).setOnClickListener {
            val ip = ipEdit.text.toString().trim()
            Prefs.saveIp(this, ip)
            Toast.makeText(this, "Saved IP: $ip", Toast.LENGTH_SHORT).show()
        }

        findViewById<Button>(R.id.btnOrders).setOnClickListener {
            startActivity(Intent(this, OrdersActivity::class.java))
        }
        findViewById<Button>(R.id.btnChat).setOnClickListener {
            startActivity(Intent(this, ChatActivity::class.java))
        }
        findViewById<Button>(R.id.btnMap).setOnClickListener {
            startActivity(Intent(this, MapActivity::class.java))
        }
        findViewById<Button>(R.id.btnCamera).setOnClickListener {
            startActivity(Intent(this, CameraActivity::class.java))
        }
    }
}
