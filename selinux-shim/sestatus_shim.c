/*
 * libselinux status shim for Android vendor service managers on Ubuntu Touch.
 *
 * On Ubuntu Touch AppArmor is the major LSM, so selinuxfs does not exist.
 * Android 12 vndservicemanager does CHECK(selinux_status_open(true) >= 0)
 * and aborts. Preloading this library answers the status calls as if SELinux
 * were present but never changing, and allows every access check (SELinux
 * enforces nothing here anyway). Everything else still goes to the real
 * libselinux.
 *
 * Deliberately has no dependencies (not even libc) so it loads into any
 * linker namespace and works with any vendor image.
 */

#define EXPORT __attribute__((visibility("default")))

EXPORT int selinux_status_open(int fallback)
{
	(void)fallback;
	return 0;
}

EXPORT void selinux_status_close(void)
{
}

EXPORT int selinux_status_updated(void)
{
	return 0;
}

EXPORT int selinux_check_access(const char *scon, const char *tcon,
				const char *tclass, const char *perm,
				void *auditdata)
{
	(void)scon; (void)tcon; (void)tclass; (void)perm; (void)auditdata;
	return 0;
}
