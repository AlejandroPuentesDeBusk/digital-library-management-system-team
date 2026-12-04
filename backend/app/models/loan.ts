import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Book from '#models/book'
import User from '#models/user'

export type LoanStatus = 'pending' | 'approved' | 'rejected' | 'returned'

/** Statuses that keep a student from requesting the same book again. */
export const ACTIVE_LOAN_STATUSES: LoanStatus[] = ['pending', 'approved']

/** Days a student can keep a book after the loan is approved. */
export const LOAN_PERIOD_DAYS = 14

export default class Loan extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare userId: number

  @column()
  declare bookId: number

  @column()
  declare status: LoanStatus

  @column.dateTime()
  declare dueAt: DateTime | null

  @column.dateTime()
  declare returnedAt: DateTime | null

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @belongsTo(() => User)
  declare user: BelongsTo<typeof User>

  @belongsTo(() => Book)
  declare book: BelongsTo<typeof Book>
}
