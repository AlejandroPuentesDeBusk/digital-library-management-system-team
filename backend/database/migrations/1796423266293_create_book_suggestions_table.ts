import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Books students ask the library to add. One row per student and work;
 * the administrator sees them grouped by work and imports or dismisses them.
 */
export default class extends BaseSchema {
  protected tableName = 'book_suggestions'

  async up() {
    this.schema.createTable(this.tableName, (table) => {
      table.increments('id').notNullable()
      table
        .integer('user_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('users')
        .onDelete('CASCADE')
      table.string('external_key', 50).notNullable()
      table.string('title', 255).notNullable()
      table.string('author', 255).notNullable()
      table.string('cover_url', 500).nullable()
      table.enum('status', ['pending', 'imported', 'dismissed']).notNullable().defaultTo('pending')

      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()

      table.unique(['user_id', 'external_key'])
      table.index(['external_key', 'status'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
