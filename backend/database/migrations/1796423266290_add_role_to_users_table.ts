import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Adds the authorization role to the starter "users" table.
 * Every new account is a student; the demo seeder promotes one admin.
 */
export default class extends BaseSchema {
  protected tableName = 'users'

  async up() {
    this.schema.alterTable(this.tableName, (table) => {
      table.enum('role', ['student', 'admin']).notNullable().defaultTo('student').after('email')
    })
  }

  async down() {
    this.schema.alterTable(this.tableName, (table) => {
      table.dropColumn('role')
    })
  }
}
