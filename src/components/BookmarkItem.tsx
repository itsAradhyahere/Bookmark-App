"use client";

import { deleteBookmark } from "@/app/actions";
import { useFormStatus } from "react-dom";
import type { Bookmark } from "@/lib/supabase/types";

interface BookmarkItemProps {
  bookmark: Bookmark;
}

function DeleteButton() {
  const { pending } = useFormStatus();
  return (
    <button
      type="submit"
      disabled={pending}
      className="flex-shrink-0 p-2 text-gray-400 hover:text-red-600 disabled:opacity-50 transition-colors"
      aria-label="Delete bookmark"
    >
      <svg
        className="w-5 h-5"
        fill="none"
        stroke="currentColor"
        viewBox="0 0 24 24"
      >
        <path
          strokeLinecap="round"
          strokeLinejoin="round"
          strokeWidth={2}
          d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16"
        />
      </svg>
    </button>
  );
}

export default function BookmarkItem({ bookmark }: BookmarkItemProps) {
  async function handleDelete() {
    await deleteBookmark(bookmark.id);
  }

  return (
    <li className="p-4 flex items-center justify-between gap-4 hover:bg-gray-50">
      <div className="min-w-0 flex-1">
        <h3 className="text-sm font-medium text-gray-900 truncate">
          {bookmark.title}
        </h3>
        <a
          href={bookmark.url}
          target="_blank"
          rel="noopener noreferrer"
          className="text-sm text-blue-600 hover:underline truncate block"
        >
          {bookmark.url}
        </a>
      </div>
      <form action={handleDelete}>
        <DeleteButton />
      </form>
    </li>
  );
}
