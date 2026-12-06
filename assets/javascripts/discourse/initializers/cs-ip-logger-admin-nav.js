import { withPluginApi } from "discourse/lib/plugin-api";

const PLUGIN_ID = "cs-ip-logger";

export default {
  name: "cs-ip-logger-admin-nav",

  initialize(container) {
    const currentUser = container.lookup("service:current-user");
    if (!currentUser?.admin) {
      return;
    }

    withPluginApi((api) => {
      api.setAdminPluginIcon?.(PLUGIN_ID, "network-wired");
      api.addAdminPluginConfigurationNav(PLUGIN_ID, [
        {
          label: "cs_ip_logger.overlaps.tab",
          route: "adminPlugins.show.cs-ip-logger-overlaps",
          description: "cs_ip_logger.overlaps.description",
        },
        {
          label: "cs_ip_logger.search.tab",
          route: "adminPlugins.show.cs-ip-logger-search",
          description: "cs_ip_logger.search.description",
        },
        {
          label: "cs_ip_logger.pairs.tab",
          route: "adminPlugins.show.cs-ip-logger-pairs",
          description: "cs_ip_logger.pairs.description",
        },
      ]);
    });
  },
};
