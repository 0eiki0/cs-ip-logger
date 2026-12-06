import getURL from "discourse/lib/get-url";

export function formatTime(value) {
  if (!value) {
    return "–";
  }
  const date = new Date(value);
  if (isNaN(date)) {
    return "–";
  }
  return date.toLocaleString(undefined, {
    dateStyle: "medium",
    timeStyle: "short",
  });
}

export function adminUserUrl(account) {
  return getURL(
    `/admin/users/${account.id}/${encodeURIComponent(account.username)}`
  );
}

export function joinList(list) {
  return (list || []).join(", ");
}
