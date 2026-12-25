package net.sakurabit.japanstationmap.core.data

import androidx.sqlite.SQLiteConnection
import androidx.sqlite.SQLiteException
import androidx.sqlite.SQLiteStatement
import androidx.sqlite.driver.bundled.BundledSQLiteDriver
import androidx.sqlite.driver.bundled.SQLITE_OPEN_READONLY
import java.io.File

internal class StationRow(private val statement: SQLiteStatement) {
    fun text(column: Int): String = optionalText(column).orEmpty()

    fun optionalText(column: Int): String? = read(column) { statement.getText(column) }

    fun real(column: Int): Double = optionalReal(column) ?: 0.0

    fun optionalReal(column: Int): Double? = read(column) { statement.getDouble(column) }

    fun integer(column: Int): Int = optionalInteger(column) ?: 0

    fun optionalInteger(column: Int): Int? = read(column) { statement.getLong(column).toInt() }

    private inline fun <Value> read(column: Int, value: () -> Value): Value? =
        if (statement.isNull(column)) null else value()
}

internal class StationConnection(file: File) : AutoCloseable {
    private val connection: SQLiteConnection =
        failing(StationDatabaseException::Open) { BundledSQLiteDriver().open(file.path, SQLITE_OPEN_READONLY) }

    val userVersion: Int
        get() = rows("PRAGMA user_version") { it.integer(0) }.sum()

    fun <Value> rows(sql: String, values: List<Any> = emptyList(), row: (StationRow) -> Value): List<Value> =
        failing(StationDatabaseException::Query) {
            connection.prepare(sql).use { statement ->
                values.forEachIndexed { index, value -> bind(statement, index + 1, value) }
                val current = StationRow(statement)
                buildList {
                    while (statement.step()) add(row(current))
                }
            }
        }

    fun <Value> first(sql: String, values: List<Any> = emptyList(), row: (StationRow) -> Value): Value? =
        rows("$sql LIMIT 1", values, row).firstOrNull()

    fun columns(table: String): Set<String> =
        rows("SELECT name FROM pragma_table_info(?1)", listOf(table)) { it.text(0) }.toSet()

    override fun close() = connection.close()

    private fun bind(statement: SQLiteStatement, index: Int, value: Any) {
        when (value) {
            is Int -> statement.bindLong(index, value.toLong())
            is Double -> statement.bindDouble(index, value)
            else -> statement.bindText(index, value.toString())
        }
    }

    private inline fun <Value> failing(wrap: (String) -> StationDatabaseException, action: () -> Value): Value =
        try {
            action()
        } catch (error: SQLiteException) {
            throw wrap(error.message.orEmpty().substringAfter(MESSAGE_MARK))
        }

    companion object {
        private const val MESSAGE_MARK = "message: "

        fun placeholders(count: Int): String = (1..maxOf(1, count)).joinToString(", ") { "?$it" }
    }
}
