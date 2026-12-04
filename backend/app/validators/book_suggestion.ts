import vine from '@vinejs/vine'

export const suggestBookValidator = vine.compile(
  vine.object({
    key: vine
      .string()
      .trim()
      .regex(/^\/works\/OL\d+W$/),
  })
)
