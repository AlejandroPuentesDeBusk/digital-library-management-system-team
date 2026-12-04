import { DateTime } from 'luxon'
import { BaseModel, belongsTo, column } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import User from '#models/user'

export type SuggestionStatus = 'pending' | 'imported' | 'dismissed'

/** A student's request for the library to add an Open Library work. */
export default class BookSuggestion extends BaseModel {
  @column({ isPrimary: true })
  declare id: number

  @column()
  declare userId: number

  /** Open Library work key, for example "/works/OL27482W". */
  @column()
  declare externalKey: string

  @column()
  declare title: string

  @column()
  declare author: string

  @column()
  declare coverUrl: string | null

  @column()
  declare status: SuggestionStatus

  @column.dateTime({ autoCreate: true })
  declare createdAt: DateTime

  @column.dateTime({ autoCreate: true, autoUpdate: true })
  declare updatedAt: DateTime | null

  @belongsTo(() => User)
  declare user: BelongsTo<typeof User>
}
