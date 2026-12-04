import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * A loan moves through: pending -> approved -> returned, or pending -> rejected.
 */
export default class extends BaseSchema {
  protected tableName = 'loans'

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
      table
        .integer('book_id')
        .unsigned()
        .notNullable()
        .references('id')
        .inTable('books')
        .onDelete('RESTRICT')
      table
        .enum('status', ['pending', 'approved', 'rejected', 'returned'])
        .notNullable()
        .defaultTo('pending')
      table.timestamp('due_at').nullable()
      table.timestamp('returned_at').nullable()

      table.timestamp('created_at').notNullable()
      table.timestamp('updated_at').nullable()

      table.index(['book_id', 'status'])
      table.index(['user_id', 'status'])
    })
  }

  async down() {
    this.schema.dropTable(this.tableName)
  }
}
