package org.loesak.esque.core.yaml

import org.loesak.esque.core.yaml.model.MigrationFile

internal class MigrationTemplateResolver(private val properties: Map<String, String>) {

  fun validate(files: List<MigrationFile>) {
    val missing =
        files
            .flatMap { it.contents.requests }
            .flatMap { definition ->
              buildList {
                addAll(PLACEHOLDER_PATTERN.findAll(definition.path).map { it.groupValues[1] })
                definition.contentType?.let {
                  addAll(PLACEHOLDER_PATTERN.findAll(it).map { m -> m.groupValues[1] })
                }
                definition.params?.values?.forEach { v ->
                  addAll(PLACEHOLDER_PATTERN.findAll(v).map { m -> m.groupValues[1] })
                }
                definition.body?.let {
                  addAll(PLACEHOLDER_PATTERN.findAll(it).map { m -> m.groupValues[1] })
                }
              }
            }
            .filter { !properties.containsKey(it) }
            .toSet()

    check(missing.isEmpty()) {
      "migration files reference template variables with no matching properties: $missing"
    }
  }

  fun resolve(
      definition: MigrationFile.MigrationFileRequestDefinition,
  ): MigrationFile.MigrationFileRequestDefinition =
      // method is intentionally not substituted
      definition.copy(
          path = substitute(definition.path),
          contentType = definition.contentType?.let { substitute(it) },
          params = definition.params?.mapValues { (_, v) -> substitute(v) },
          body = definition.body?.let { substitute(it) },
      )

  // called by MigrationFileLoader during load() to resolve all requests before checksum computation
  fun resolveContents(
      contents: MigrationFile.MigrationFileContents,
  ): MigrationFile.MigrationFileContents =
      contents.copy(requests = contents.requests.map { resolve(it) })

  private fun substitute(text: String): String =
      PLACEHOLDER_PATTERN.replace(text) { match ->
        val key = match.groupValues[1]
        properties[key]
            ?: throw IllegalStateException(
                "unresolved template variable '#{$key}' — was validate() called?",
            )
      }

  companion object {
    private val PLACEHOLDER_PATTERN = Regex("""#\{([a-zA-Z0-9._\-]+)}""")
  }
}
