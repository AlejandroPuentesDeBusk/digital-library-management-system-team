import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Local inventory. Open Library only provides metadata; the number of
 * copies the library owns always lives here.
 */
export default class extends BaseSchema {
  protected tableName = 'books'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id').notNullable()
      table.string('title', 255).notNullable()
      table.string('author', 255).notNullable()
      table.string('external_key', 50).nullable().unique()
      table.string('cover_url', 500).nullable()
      table.integer('copies').unsigned().notNullable().defaultTo(1)

      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()

      table.index(['title'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
