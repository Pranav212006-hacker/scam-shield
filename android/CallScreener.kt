// Android hands every incoming call from a number NOT in your contacts to this service
// before the phone rings (only after you choose Scam Shield as "Caller ID & spam app").
// We look at the number only - never the call audio - and warn, silence or block.
package com.pranavshimpi.scam_shield

import android.os.Build
import android.telecom.Call
import android.telecom.CallScreeningService

class CallScreener : CallScreeningService() {
    override fun onScreenCall(details: Call.Details) {
        val response = CallResponse.Builder()
        try {
            val prefs = Prefs.of(this)
            val incoming = Build.VERSION.SDK_INT < 29 ||
                details.callDirection == Call.Details.DIRECTION_INCOMING
            val number = details.handle?.schemeSpecificPart
            if (incoming && prefs.getBoolean(Prefs.CALL_PROTECT, true)) {
                val check = CallGuard.check(this, number)
                if (check != null) {
                    Prefs.increment(this, Prefs.STAT_CALLS)
                    if ("r_blocked" in check.reasons) {
                        // You blocked this number yourself: reject it quietly.
                        response.setDisallowCall(true).setRejectCall(true).setSkipNotification(true)
                    } else {
                        if (check.risk == CallRisk.HIGH && Build.VERSION.SDK_INT >= 29 &&
                            prefs.getBoolean(Prefs.SILENCE_RISKY, false)
                        ) {
                            response.setSilenceCall(true)
                        }
                        CallAlerts.show(this, check, whatsapp = false)
                    }
                }
            }
        } catch (_: Throwable) {
            // Never get in the way of a call because of an error.
        }
        respondToCall(details, response.build())
    }
}
