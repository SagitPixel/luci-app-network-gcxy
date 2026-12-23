include $(TOPDIR)/rules.mk

PKG_NAME:=network-gcxy
PKG_VERSION:=2.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-3.0-only
PKG_MAINTAINER:=SagitPixel
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)

include $(INCLUDE_DIR)/package.mk

define Package/network-gcxy
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Campus Network Auto Authentication
  PKGARCH:=all
  DEPENDS:=+luci-base +rpcd +curl +ca-bundle +flock +jshn +jsonfilter
endef

define Package/network-gcxy/description
  Campus network authentication and connection monitor with a JavaScript LuCI interface.
endef

define Package/network-gcxy/conffiles
/etc/config/network-gcxy
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/network-gcxy/install
	$(INSTALL_DIR) $(1)/etc/config $(1)/etc/init.d $(1)/etc/uci-defaults
	$(INSTALL_DIR) $(1)/usr/bin $(1)/usr/libexec/rpcd
	$(INSTALL_DIR) $(1)/usr/share/luci/menu.d $(1)/usr/share/rpcd/acl.d
	$(INSTALL_DIR) $(1)/www/luci-static/resources/view

	$(INSTALL_CONF) ./root/etc/config/network-gcxy $(1)/etc/config/
	$(INSTALL_BIN) ./root/etc/init.d/network-gcxy $(1)/etc/init.d/
	$(INSTALL_BIN) ./root/etc/uci-defaults/99-network-gcxy $(1)/etc/uci-defaults/
	$(INSTALL_BIN) ./root/usr/bin/network-gcxy.sh $(1)/usr/bin/
	$(INSTALL_BIN) ./root/usr/libexec/rpcd/luci.network-gcxy $(1)/usr/libexec/rpcd/
	$(INSTALL_DATA) ./root/usr/share/luci/menu.d/network-gcxy.json $(1)/usr/share/luci/menu.d/
	$(INSTALL_DATA) ./root/usr/share/rpcd/acl.d/network-gcxy.json $(1)/usr/share/rpcd/acl.d/
	$(INSTALL_DATA) ./htdocs/luci-static/resources/view/network-gcxy.js $(1)/www/luci-static/resources/view/
endef

$(eval $(call BuildPackage,network-gcxy))
