// SPDX-License-Identifier: GPL-2.0
/*
 * Julier: seletor de nivel de overclock, sem recompilar.
 *
 *   /sys/power/julier_oc   0 = desligado, 1 = moderado, 2 = completo
 *   julier_oc=N            mesmo valor pela linha de comando do kernel
 *
 * Os niveis apenas limitam a frequencia maxima. As tensoes da tabela da GPU
 * nao mudam entre eles.
 */
#include <linux/init.h>
#include <linux/kernel.h>
#include <linux/kobject.h>
#include <linux/mutex.h>
#include <linux/pm_qos.h>
#include <linux/sysfs.h>

#ifdef CONFIG_MALI_EXYNOS_CLOCK
int gpex_clock_julier_cap(int clock);
#else
static inline int gpex_clock_julier_cap(int clock) { return 0; }
#endif

#define JULIER_OC_LEVELS	3

struct julier_oc_caps {
	s32 cl0, cl1, cl2;	/* kHz */
	int gpu;		/* kHz, 0 = sem limite */
};

static const struct julier_oc_caps caps[JULIER_OC_LEVELS] = {
	{ 1950000, 2314000, 2730000, 702000 },
	{ 1950000, 2314000, 2730000, 858000 },
	{ INT_MAX, INT_MAX, INT_MAX, 0 },
};

static unsigned int level = 2;
static DEFINE_MUTEX(julier_oc_lock);
static struct pm_qos_request qos_cl0, qos_cl1, qos_cl2;

static int __init julier_oc_setup(char *str)
{
	unsigned int val;

	if (!kstrtouint(str, 0, &val) && val < JULIER_OC_LEVELS)
		level = val;
	return 1;
}
__setup("julier_oc=", julier_oc_setup);

static int julier_oc_apply(unsigned int val)
{
	pm_qos_update_request(&qos_cl0, caps[val].cl0);
	pm_qos_update_request(&qos_cl1, caps[val].cl1);
	pm_qos_update_request(&qos_cl2, caps[val].cl2);

	return gpex_clock_julier_cap(caps[val].gpu);
}

static ssize_t julier_oc_show(struct kobject *kobj,
			      struct kobj_attribute *attr, char *buf)
{
	return sprintf(buf, "%u\n", level);
}

static ssize_t julier_oc_store(struct kobject *kobj,
			       struct kobj_attribute *attr,
			       const char *buf, size_t count)
{
	unsigned int val;
	int ret;

	if (kstrtouint(buf, 0, &val) || val >= JULIER_OC_LEVELS)
		return -EINVAL;

	mutex_lock(&julier_oc_lock);
	ret = julier_oc_apply(val);
	if (!ret)
		level = val;
	mutex_unlock(&julier_oc_lock);

	return ret ? ret : count;
}

static struct kobj_attribute julier_oc_attr =
	__ATTR(julier_oc, 0644, julier_oc_show, julier_oc_store);

static int __init julier_oc_init(void)
{
	pm_qos_add_request(&qos_cl0, PM_QOS_CLUSTER0_FREQ_MAX, INT_MAX);
	pm_qos_add_request(&qos_cl1, PM_QOS_CLUSTER1_FREQ_MAX, INT_MAX);
	pm_qos_add_request(&qos_cl2, PM_QOS_CLUSTER2_FREQ_MAX, INT_MAX);

	/* no nivel completo nao ha nada a limitar na inicializacao */
	if (level != 2 && julier_oc_apply(level))
		pr_warn("julier_oc: nao foi possivel limitar a GPU\n");

	return sysfs_create_file(power_kobj, &julier_oc_attr.attr);
}
late_initcall(julier_oc_init);
