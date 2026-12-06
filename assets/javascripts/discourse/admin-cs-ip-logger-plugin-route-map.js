export default {
  resource: "admin.adminPlugins.show",
  path: "/plugins",

  map() {
    this.route("cs-ip-logger-overlaps", { path: "overlaps" });
    this.route("cs-ip-logger-search", { path: "search" });
    this.route("cs-ip-logger-pairs", { path: "exceptions" });
  },
};
