package com.example.poultryfarm.updates

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class UpdateJobService : JobService() {
    private val stopped = ConcurrentHashMap<Int, AtomicBoolean>()
    private val executor = Executors.newSingleThreadExecutor()

    override fun onStartJob(params: JobParameters): Boolean {
        val cancelled = AtomicBoolean(false)
        stopped[params.jobId] = cancelled
        executor.execute {
            val retry = AppUpdater(applicationContext).check { cancelled.get() }
            Handler(Looper.getMainLooper()).post {
                if (stopped.remove(params.jobId, cancelled) && !cancelled.get()) jobFinished(params, retry)
            }
        }
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        stopped.remove(params.jobId)?.set(true)
        return true
    }

    override fun onDestroy() {
        stopped.values.forEach { it.set(true) }
        executor.shutdownNow()
        super.onDestroy()
    }

    companion object {
        private const val PERIODIC = 60401
        private const val IMMEDIATE = 60402
        private fun scheduler(context: Context) = context.getSystemService(JobScheduler::class.java)
        fun cancel(context: Context) {
            scheduler(context).cancel(PERIODIC)
            scheduler(context).cancel(IMMEDIATE)
        }
        fun schedule(context: Context) {
            val manager = scheduler(context)
            if (manager.getPendingJob(PERIODIC) == null) {
                check(manager.schedule(builder(context, PERIODIC).setPeriodic(6 * 60 * 60 * 1000L).setPersisted(true).build()) == JobScheduler.RESULT_SUCCESS)
            }
        }
        fun checkNow(context: Context, force: Boolean = false) {
            if (!AppUpdater(context).shouldCheck(force)) return
            val manager = scheduler(context)
            if (manager.getPendingJob(IMMEDIATE) == null) {
                check(manager.schedule(builder(context, IMMEDIATE).setBackoffCriteria(60_000, JobInfo.BACKOFF_POLICY_EXPONENTIAL).build()) == JobScheduler.RESULT_SUCCESS)
            }
        }
        private fun builder(context: Context, id: Int) = JobInfo.Builder(id, ComponentName(context, UpdateJobService::class.java))
            .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
    }
}
