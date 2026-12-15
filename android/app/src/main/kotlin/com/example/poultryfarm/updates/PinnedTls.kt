package com.example.poultryfarm.updates

import android.content.Context
import java.io.FileNotFoundException
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URI
import java.security.KeyStore
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLContext
import javax.net.ssl.SSLSocketFactory
import javax.net.ssl.TrustManagerFactory
import javax.net.ssl.X509TrustManager

/** Loads an optional pinned public certificate for the local update server. */
object PinnedTls {
    const val DEFAULT_CERT_ASSET = "update_server.crt"

    fun trustManagerForCertificate(input: InputStream): X509TrustManager {
        val certFactory = CertificateFactory.getInstance("X.509")
        val certificate = certFactory.generateCertificate(input) as X509Certificate
        val keyStore = KeyStore.getInstance(KeyStore.getDefaultType()).apply {
            load(null, null)
            setCertificateEntry("pinned-update-server", certificate)
        }
        val tmf = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm()).apply {
            init(keyStore)
        }
        return tmf.trustManagers.filterIsInstance<X509TrustManager>().first()
    }

    fun sslSocketFactoryForCertificate(input: InputStream): SSLSocketFactory {
        val trustManager = trustManagerForCertificate(input)
        val sslContext = SSLContext.getInstance("TLS").apply {
            init(null, arrayOf(trustManager), null)
        }
        return sslContext.socketFactory
    }

    fun fromAssetOrNull(context: Context, assetName: String = DEFAULT_CERT_ASSET): SSLSocketFactory? =
        try {
            context.assets.open(assetName).use { sslSocketFactoryForCertificate(it) }
        } catch (_: FileNotFoundException) {
            null
        }

    fun openConnection(uri: URI, socketFactory: SSLSocketFactory?): HttpURLConnection {
        val connection = uri.toURL().openConnection() as HttpURLConnection
        if (socketFactory != null && connection is HttpsURLConnection) {
            connection.sslSocketFactory = socketFactory
        }
        return connection
    }
}
